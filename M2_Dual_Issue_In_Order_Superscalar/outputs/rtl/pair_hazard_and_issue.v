// ============================================================================
// pair_hazard_and_issue.v -- M2 Dual-Issue Hazard, Resource & Policy Controller
//   POLICY = 0: Policy A -- In-order issue, IN-ORDER completion
//   POLICY = 1: Policy B -- In-order issue, OUT-OF-ORDER completion
//   UNIT_LATENCY_MODE = 0: Int=1, LSU=2, FP=3 cycles
//   UNIT_LATENCY_MODE = 1: All units 1 cycle (Sheet 4 Q1 comparison mode)
//
// FU encoding: 2'd0=ALU0 (branch-capable), 2'd1=ALU1, 2'd2=FPU, 2'd3=LSU
// ============================================================================
`include "ece447_defs.vh"

module pair_hazard_and_issue #(
    parameter POLICY = 0,
    parameter UNIT_LATENCY_MODE = 0
) (
    input  wire       valid0,
    input  wire       valid1,
    input  wire [4:0] i0_rs1_id,
    input  wire [4:0] i0_rs2_id,
    input  wire [4:0] i0_rd_id,
    input  wire       i0_use_rs1,
    input  wire       i0_use_rs2,
    input  wire       i0_reg_write,
    input  wire       i0_is_fp_op,
    input  wire       i0_mem_read,
    input  wire       i0_mem_write,
    input  wire [2:0] i0_branch_type,
    input  wire       i0_is_halt,
    input  wire [4:0] i1_rs1_id,
    input  wire [4:0] i1_rs2_id,
    input  wire [4:0] i1_rd_id,
    input  wire       i1_use_rs1,
    input  wire       i1_use_rs2,
    input  wire       i1_reg_write,
    input  wire       i1_is_fp_op,
    input  wire       i1_mem_read,
    input  wire       i1_mem_write,
    input  wire [2:0] i1_branch_type,
    input  wire       i1_is_halt,
    // Non-completing in-flight scoreboard tags
    input  wire       fp_s1_valid,
    input  wire [4:0] fp_s1_rd_id,
    input  wire       fp_s2_valid,
    input  wire [4:0] fp_s2_rd_id,
    input  wire       lsu_s1_valid,
    input  wire       lsu_s1_reg_write,
    input  wire [4:0] lsu_s1_rd_id,
    // Issue outputs
    output wire       issue0,
    output wire       issue1,
    output reg  [1:0] i0_fu,
    output reg  [1:0] i1_fu,
    // Diagnostic / counter flags
    output wire       stall_data,
    output wire       stall_struct,
    output wire       stall_inorder_comp,
    output wire       flag_pair_raw,
    output wire       flag_pair_war,
    output wire       flag_pair_waw,
    output wire       flag_waw_stall
);
    localparam FU_ALU0 = 2'd0;
    localparam FU_ALU1 = 2'd1;
    localparam FU_FPU  = 2'd2;
    localparam FU_LSU  = 2'd3;

    wire i0_is_lsu    = i0_mem_read || i0_mem_write;
    wire i1_is_lsu    = i1_mem_read || i1_mem_write;
    wire i0_is_branch = (i0_branch_type != `BR_NONE);
    wire i1_is_branch = (i1_branch_type != `BR_NONE);

    // Instruction execution latencies
    wire [1:0] i0_lat = (UNIT_LATENCY_MODE != 0) ? 2'd1 :
                        i0_is_fp_op              ? 2'd3 :
                        i0_is_lsu                ? 2'd2 : 2'd1;
    wire [1:0] i1_lat = (UNIT_LATENCY_MODE != 0) ? 2'd1 :
                        i1_is_fp_op              ? 2'd3 :
                        i1_is_lsu                ? 2'd2 : 2'd1;

    // Max remaining cycles of older non-completing instructions in flight
    // fp_s1 -> finishes in 2 more cycles; fp_s2 / lsu_s1 -> finish in 1 more cycle
    wire [1:0] max_inflight_rem = fp_s1_valid                  ? 2'd2 :
                                  (fp_s2_valid || lsu_s1_valid) ? 2'd1 : 2'd0;

    // Helper checks against non-completing in-flight destinations
    wire i0_raw_fp1  = fp_s1_valid && (fp_s1_rd_id != 5'd0) &&
                       ((i0_use_rs1 && (i0_rs1_id == fp_s1_rd_id)) ||
                        (i0_use_rs2 && (i0_rs2_id == fp_s1_rd_id)));
    wire i0_raw_lsu  = lsu_s1_valid && lsu_s1_reg_write && (lsu_s1_rd_id != 5'd0) &&
                       ((i0_use_rs1 && (i0_rs1_id == lsu_s1_rd_id)) ||
                        (i0_use_rs2 && (i0_rs2_id == lsu_s1_rd_id)));
    wire i0_raw_infl = i0_raw_fp1 || i0_raw_lsu;

    wire i0_waw_fp1  = i0_reg_write && (i0_rd_id != 5'd0) && fp_s1_valid && (i0_rd_id == fp_s1_rd_id);
    wire i0_waw_fp2  = i0_reg_write && (i0_rd_id != 5'd0) && fp_s2_valid && (i0_rd_id == fp_s2_rd_id);
    wire i0_waw_lsu  = i0_reg_write && (i0_rd_id != 5'd0) && lsu_s1_valid && lsu_s1_reg_write && (i0_rd_id == lsu_s1_rd_id);
    wire i0_waw_infl = i0_waw_fp1 || i0_waw_fp2 || i0_waw_lsu;

    // Note: if fp_s2 is valid during cycle t, its result is already computed and
    // bypassed by regfile_fp_dual's WB-to-ID bypass; however for I0 WAW safety we
    // still stall if i0_waw_fp2 so younger never writes before older completes.
    wire i0_inorder_stall = (POLICY == 0) && (i0_lat < max_inflight_rem);

    assign issue0 = valid0 && !i0_is_halt && !i0_raw_infl && !i0_waw_infl && !i0_inorder_stall;

    // Intra-pair hazards (I0 -> I1)
    wire pair_raw = i0_reg_write && (i0_rd_id != 5'd0) &&
                    ((i1_use_rs1 && (i1_rs1_id == i0_rd_id)) ||
                     (i1_use_rs2 && (i1_rs2_id == i0_rd_id)));
    wire pair_waw = i0_reg_write && i1_reg_write && (i0_rd_id != 5'd0) && (i0_rd_id == i1_rd_id);
    wire pair_war = i1_reg_write && (i1_rd_id != 5'd0) &&
                    ((i0_use_rs1 && (i0_rs1_id == i1_rd_id)) ||
                     (i0_use_rs2 && (i0_rs2_id == i1_rd_id)));

    wire i1_raw_fp1  = fp_s1_valid && (fp_s1_rd_id != 5'd0) &&
                       ((i1_use_rs1 && (i1_rs1_id == fp_s1_rd_id)) ||
                        (i1_use_rs2 && (i1_rs2_id == fp_s1_rd_id)));
    wire i1_raw_lsu  = lsu_s1_valid && lsu_s1_reg_write && (lsu_s1_rd_id != 5'd0) &&
                       ((i1_use_rs1 && (i1_rs1_id == lsu_s1_rd_id)) ||
                        (i1_use_rs2 && (i1_rs2_id == lsu_s1_rd_id)));
    wire i1_raw_infl = i1_raw_fp1 || i1_raw_lsu;

    wire i1_waw_fp1  = i1_reg_write && (i1_rd_id != 5'd0) && fp_s1_valid && (i1_rd_id == fp_s1_rd_id);
    wire i1_waw_fp2  = i1_reg_write && (i1_rd_id != 5'd0) && fp_s2_valid && (i1_rd_id == fp_s2_rd_id);
    wire i1_waw_lsu  = i1_reg_write && (i1_rd_id != 5'd0) && lsu_s1_valid && lsu_s1_reg_write && (i1_rd_id == lsu_s1_rd_id);
    wire i1_waw_infl = i1_waw_fp1 || i1_waw_fp2 || i1_waw_lsu;

    wire pair_struct       = (i0_is_fp_op && i1_is_fp_op) ||
                             (i0_is_lsu   && i1_is_lsu)   ||
                             (i0_is_branch && i1_is_branch);
    wire i0_branch_barrier = i0_is_branch;
    wire i1_inorder_stall  = (POLICY == 0) &&
                             ((i1_lat < max_inflight_rem) || (i1_lat < i0_lat));

    assign issue1 = issue0 && valid1 && !i1_is_halt &&
                    !pair_raw && !pair_waw && !i1_raw_infl && !i1_waw_infl &&
                    !pair_struct && !i0_branch_barrier && !i1_inorder_stall;

    // FU assignment (branches always assigned to ALU0!)
    always @(*) begin
        i0_fu = FU_ALU0;
        i1_fu = FU_ALU1;

        if (i0_is_fp_op)      i0_fu = FU_FPU;
        else if (i0_is_lsu)   i0_fu = FU_LSU;
        else if (issue1 && i1_is_branch) i0_fu = FU_ALU1; // let I1 branch take ALU0
        else                  i0_fu = FU_ALU0;

        if (i1_is_fp_op)      i1_fu = FU_FPU;
        else if (i1_is_lsu)   i1_fu = FU_LSU;
        else if (i1_is_branch) i1_fu = FU_ALU0;
        else if (i0_fu == FU_ALU0) i1_fu = FU_ALU1;
        else                  i1_fu = FU_ALU0;
    end

    // Diagnostic & counter outputs
    assign flag_pair_raw      = valid0 && valid1 && !i0_is_halt && !i1_is_halt && pair_raw;
    assign flag_pair_war      = valid0 && valid1 && !i0_is_halt && !i1_is_halt && pair_war;
    assign flag_pair_waw      = valid0 && valid1 && !i0_is_halt && !i1_is_halt && pair_waw;
    assign flag_waw_stall     = (valid0 && !i0_is_halt && i0_waw_infl) ||
                                (issue0 && valid1 && !i1_is_halt && (pair_waw || i1_waw_infl));
    assign stall_data         = (valid0 && !i0_is_halt && (i0_raw_infl || i0_waw_infl)) ||
                                (issue0 && valid1 && !i1_is_halt && (pair_raw || pair_waw || i1_raw_infl || i1_waw_infl));
    assign stall_struct       = issue0 && valid1 && !i1_is_halt && !pair_raw && !pair_waw &&
                                !i1_raw_infl && !i1_waw_infl && pair_struct;
    assign stall_inorder_comp = (valid0 && !i0_is_halt && !i0_raw_infl && !i0_waw_infl && i0_inorder_stall) ||
                                (issue0 && valid1 && !i1_is_halt && !pair_raw && !pair_waw &&
                                 !i1_raw_infl && !i1_waw_infl && !pair_struct && !i0_branch_barrier && i1_inorder_stall);
endmodule
