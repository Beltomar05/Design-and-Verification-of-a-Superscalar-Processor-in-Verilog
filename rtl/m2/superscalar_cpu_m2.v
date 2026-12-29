// ============================================================================
// superscalar_cpu_m2.v -- Milestone 2 Dual-Issue In-Order Superscalar Core
//   POLICY = 0: Policy A -- In-order issue, IN-ORDER completion
//   POLICY = 1: Policy B -- In-order issue, OUT-OF-ORDER completion
//   UNIT_LATENCY_MODE = 0: Int=1, LSU=2, FP=3 cycles (realistic comparison)
//   UNIT_LATENCY_MODE = 1: All units 1 cycle (Sheet 4 Q1 comparison mode)
//
// Reuses verified M1 modules: decoder, alu_int (2x), alu_fp (via alu_fp_pipe),
// dmem (u_dmem). Testbench hierarchy preserves u_imem.mem, u_dmem.mem,
// u_irf.regs, u_frf.regs.
// ============================================================================
`include "ece447_defs.vh"

module superscalar_cpu_m2 #(
    parameter POLICY = 0,
    parameter UNIT_LATENCY_MODE = 0,
    parameter IMEM_WORDS = 1024,
    parameter DMEM_WORDS = 1024,
    parameter IMEM_FILE  = "",
    parameter DMEM_FILE  = ""
) (
    input  wire        clk,
    input  wire        rst,
    output reg         halted,
    output wire [31:0] pc_out,
    // Core metrics
    output reg  [31:0] cycle_count,
    output reg  [31:0] instr_committed,
    output reg  [31:0] dual_issue_cycles,
    output reg  [31:0] single_issue_cycles,
    output reg  [31:0] stall_data_hazard,
    output reg  [31:0] stall_structural,
    output reg  [31:0] stall_branch_flush,
    output reg  [31:0] stall_inorder_comp,
    output reg  [31:0] branch_count,
    output reg  [31:0] branch_mispredict_count,
    output reg  [31:0] war_detected_count,
    output reg  [31:0] waw_stall_count,
    // FU busy counters
    output reg  [31:0] alu0_busy_cycles,
    output reg  [31:0] alu1_busy_cycles,
    output reg  [31:0] fpu_busy_cycles,
    output reg  [31:0] lsu_busy_cycles,
    // Cycle-by-cycle debug trace outputs
    output wire        dbg_issue0,
    output wire        dbg_issue1,
    output wire [31:0] dbg_pc0,
    output wire [31:0] dbg_pc1,
    output wire [1:0]  dbg_fu0,
    output wire [1:0]  dbg_fu1,
    output wire        dbg_fp_wb_valid,
    output wire [31:0] dbg_fp_wb_pc,
    output wire        dbg_lsu_wb_valid,
    output wire [31:0] dbg_lsu_wb_pc,
    output wire        dbg_stall_data,
    output wire        dbg_stall_struct,
    output wire        dbg_stall_inorder,
    output wire        dbg_branch_taken
);
    localparam FU_ALU0 = 2'd0;
    localparam FU_ALU1 = 2'd1;
    localparam FU_FPU  = 2'd2;
    localparam FU_LSU  = 2'd3;

    // ------------------------------------------------------------------------
    // Stage 1: Dual Fetch (PC, PC+4)
    // ------------------------------------------------------------------------
    reg  [31:0] pc;
    wire [31:0] imem_rdata0, imem_rdata1;
    assign pc_out = pc;

    imem_dual #(
        .WORDS(IMEM_WORDS),
        .INIT_FILE(IMEM_FILE)
    ) u_imem (
        .addr0 (pc),
        .addr1 (pc + 32'd4),
        .rdata0(imem_rdata0),
        .rdata1(imem_rdata1)
    );

    // 2-entry IF/ID Fetch Buffer
    reg        valid0, valid1;
    reg [31:0] pc0, pc1;
    reg [31:0] instr0, instr1;

    // ------------------------------------------------------------------------
    // Stage 2: Dual Decode (2x verified M1 decoder)
    // ------------------------------------------------------------------------
    wire [3:0]  i0_rd, i0_rs1, i0_rs2;
    wire [4:0]  i0_rd_id, i0_rs1_id, i0_rs2_id;
    wire        i0_use_rs1, i0_use_rs2, i0_rs1_is_fp, i0_rs2_is_fp, i0_dst_is_fp;
    wire        i0_reg_write, i0_mem_read, i0_mem_write, i0_mem_to_reg;
    wire        i0_alu_src_imm, i0_alu_use_shamt, i0_is_fp_op;
    wire [3:0]  i0_alu_op;
    wire [1:0]  i0_fp_op;
    wire [2:0]  i0_branch_type;
    wire        i0_is_halt, i0_is_nop;
    wire [31:0] i0_imm_ext;
    wire [4:0]  i0_shamt;

    decoder u_dec0 (
        .instr(instr0), .rd(i0_rd), .rs1(i0_rs1), .rs2(i0_rs2),
        .rd_id(i0_rd_id), .rs1_id(i0_rs1_id), .rs2_id(i0_rs2_id),
        .use_rs1(i0_use_rs1), .use_rs2(i0_use_rs2),
        .rs1_is_fp(i0_rs1_is_fp), .rs2_is_fp(i0_rs2_is_fp), .dst_is_fp(i0_dst_is_fp),
        .reg_write(i0_reg_write), .mem_read(i0_mem_read), .mem_write(i0_mem_write),
        .mem_to_reg(i0_mem_to_reg), .alu_src_imm(i0_alu_src_imm),
        .alu_use_shamt(i0_alu_use_shamt), .is_fp_op(i0_is_fp_op),
        .alu_op(i0_alu_op), .fp_op(i0_fp_op), .branch_type(i0_branch_type),
        .is_halt(i0_is_halt), .is_nop(i0_is_nop), .imm_ext(i0_imm_ext), .shamt(i0_shamt)
    );

    wire [3:0]  i1_rd, i1_rs1, i1_rs2;
    wire [4:0]  i1_rd_id, i1_rs1_id, i1_rs2_id;
    wire        i1_use_rs1, i1_use_rs2, i1_rs1_is_fp, i1_rs2_is_fp, i1_dst_is_fp;
    wire        i1_reg_write, i1_mem_read, i1_mem_write, i1_mem_to_reg;
    wire        i1_alu_src_imm, i1_alu_use_shamt, i1_is_fp_op;
    wire [3:0]  i1_alu_op;
    wire [1:0]  i1_fp_op;
    wire [2:0]  i1_branch_type;
    wire        i1_is_halt, i1_is_nop;
    wire [31:0] i1_imm_ext;
    wire [4:0]  i1_shamt;

    decoder u_dec1 (
        .instr(instr1), .rd(i1_rd), .rs1(i1_rs1), .rs2(i1_rs2),
        .rd_id(i1_rd_id), .rs1_id(i1_rs1_id), .rs2_id(i1_rs2_id),
        .use_rs1(i1_use_rs1), .use_rs2(i1_use_rs2),
        .rs1_is_fp(i1_rs1_is_fp), .rs2_is_fp(i1_rs2_is_fp), .dst_is_fp(i1_dst_is_fp),
        .reg_write(i1_reg_write), .mem_read(i1_mem_read), .mem_write(i1_mem_write),
        .mem_to_reg(i1_mem_to_reg), .alu_src_imm(i1_alu_src_imm),
        .alu_use_shamt(i1_alu_use_shamt), .is_fp_op(i1_is_fp_op),
        .alu_op(i1_alu_op), .fp_op(i1_fp_op), .branch_type(i1_branch_type),
        .is_halt(i1_is_halt), .is_nop(i1_is_nop), .imm_ext(i1_imm_ext), .shamt(i1_shamt)
    );

    // ------------------------------------------------------------------------
    // Scoreboard Wires from Pipelined Units
    // ------------------------------------------------------------------------
    wire        fp_s1_valid, fp_s2_valid, fp_busy, fp_out_valid;
    wire [4:0]  fp_s1_rd_id, fp_s2_rd_id, fp_out_rd_id;
    wire [3:0]  fp_out_rd;
    wire [31:0] fp_out_result, fp_out_pc;

    wire        lsu_s1_valid, lsu_s1_reg_write, lsu_busy, lsu_out_valid;
    wire        lsu_out_reg_write, lsu_out_dst_is_fp;
    wire [4:0]  lsu_s1_rd_id, lsu_out_rd_id;
    wire [3:0]  lsu_out_rd;
    wire [31:0] lsu_out_rdata, lsu_out_pc;

    // ------------------------------------------------------------------------
    // Stage 3: Pair Hazard, Resource & Policy Issue Controller
    // ------------------------------------------------------------------------
    wire       issue0, issue1;
    wire [1:0] i0_fu, i1_fu;
    wire       stall_data, stall_struct, w_stall_inorder;
    wire       flag_pair_raw, flag_pair_war, flag_pair_waw, flag_waw_stall;

    pair_hazard_and_issue #(
        .POLICY(POLICY),
        .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)
    ) u_issue (
        .valid0(valid0), .valid1(valid1),
        .i0_rs1_id(i0_rs1_id), .i0_rs2_id(i0_rs2_id), .i0_rd_id(i0_rd_id),
        .i0_use_rs1(i0_use_rs1), .i0_use_rs2(i0_use_rs2), .i0_reg_write(i0_reg_write),
        .i0_is_fp_op(i0_is_fp_op), .i0_mem_read(i0_mem_read), .i0_mem_write(i0_mem_write),
        .i0_branch_type(i0_branch_type), .i0_is_halt(i0_is_halt),
        .i1_rs1_id(i1_rs1_id), .i1_rs2_id(i1_rs2_id), .i1_rd_id(i1_rd_id),
        .i1_use_rs1(i1_use_rs1), .i1_use_rs2(i1_use_rs2), .i1_reg_write(i1_reg_write),
        .i1_is_fp_op(i1_is_fp_op), .i1_mem_read(i1_mem_read), .i1_mem_write(i1_mem_write),
        .i1_branch_type(i1_branch_type), .i1_is_halt(i1_is_halt),
        .fp_s1_valid(fp_s1_valid), .fp_s1_rd_id(fp_s1_rd_id),
        .fp_s2_valid(fp_s2_valid), .fp_s2_rd_id(fp_s2_rd_id),
        .lsu_s1_valid(lsu_s1_valid), .lsu_s1_reg_write(lsu_s1_reg_write), .lsu_s1_rd_id(lsu_s1_rd_id),
        .issue0(issue0), .issue1(issue1), .i0_fu(i0_fu), .i1_fu(i1_fu),
        .stall_data(stall_data), .stall_struct(stall_struct),
        .stall_inorder_comp(w_stall_inorder),
        .flag_pair_raw(flag_pair_raw), .flag_pair_war(flag_pair_war),
        .flag_pair_waw(flag_pair_waw), .flag_waw_stall(flag_waw_stall)
    );

    // ------------------------------------------------------------------------
    // Multi-Port Register Files (with internal WB-to-ID bypass!)
    // ------------------------------------------------------------------------
    wire [31:0] irf_r0a, irf_r0b, irf_r1a, irf_r1b;
    wire [31:0] frf_r0a, frf_r0b, frf_r1a, frf_r1b;

    wire alu0_wb_we, alu1_wb_we;
    wire [3:0] alu0_wb_rd, alu1_wb_rd;
    wire [31:0] alu0_result, alu1_result;

    wire lsu_int_we = !halted && lsu_out_valid && lsu_out_reg_write && !lsu_out_dst_is_fp;
    wire lsu_fp_we  = !halted && lsu_out_valid && lsu_out_reg_write &&  lsu_out_dst_is_fp;
    wire fp_wb_we   = !halted && fp_out_valid;

    regfile_int_dual #(.UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)) u_irf (
        .clk(clk), .rst(rst),
        .raddr0a(i0_rs1), .raddr0b(i0_rs2), .raddr1a(i1_rs1), .raddr1b(i1_rs2),
        .rdata0a(irf_r0a), .rdata0b(irf_r0b), .rdata1a(irf_r1a), .rdata1b(irf_r1b),
        .we0(alu0_wb_we), .waddr0(alu0_wb_rd), .wdata0(alu0_result),
        .we1(alu1_wb_we), .waddr1(alu1_wb_rd), .wdata1(alu1_result),
        .we2(lsu_int_we), .waddr2(lsu_out_rd), .wdata2(lsu_out_rdata)
    );

    regfile_fp_dual #(.UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)) u_frf (
        .clk(clk), .rst(rst),
        .raddr0a(i0_rs1), .raddr0b(i0_rs2), .raddr1a(i1_rs1), .raddr1b(i1_rs2),
        .rdata0a(frf_r0a), .rdata0b(frf_r0b), .rdata1a(frf_r1a), .rdata1b(frf_r1b),
        .we0(fp_wb_we),   .waddr0(fp_out_rd),  .wdata0(fp_out_result),
        .we1(lsu_fp_we),  .waddr1(lsu_out_rd), .wdata1(lsu_out_rdata)
    );

    wire [31:0] i0_op_a = i0_rs1_is_fp ? frf_r0a : irf_r0a;
    wire [31:0] i0_op_b = i0_rs2_is_fp ? frf_r0b : irf_r0b;
    wire [31:0] i1_op_a = i1_rs1_is_fp ? frf_r1a : irf_r1a;
    wire [31:0] i1_op_b = i1_rs2_is_fp ? frf_r1b : irf_r1b;

    // ------------------------------------------------------------------------
    // Stage 4: Functional Units (2x Int ALU, 1x FP Pipe, 1x LSU Pipe + dmem)
    // ------------------------------------------------------------------------
    wire alu0_from_i0 = issue0 && (i0_fu == FU_ALU0);
    wire alu0_from_i1 = issue1 && (i1_fu == FU_ALU0);
    wire alu0_active  = !halted && (alu0_from_i0 || alu0_from_i1);

    wire [31:0] alu0_a     = alu0_from_i1 ? i1_op_a : i0_op_a;
    wire [31:0] alu0_raw_b = alu0_from_i1 ? i1_op_b : i0_op_b;
    wire [31:0] alu0_imm   = alu0_from_i1 ? i1_imm_ext : i0_imm_ext;
    wire [4:0]  alu0_shamt = alu0_from_i1 ? i1_shamt : i0_shamt;
    wire        alu0_use_i = alu0_from_i1 ? i1_alu_src_imm : i0_alu_src_imm;
    wire        alu0_use_s = alu0_from_i1 ? i1_alu_use_shamt : i0_alu_use_shamt;
    wire [3:0]  alu0_op    = alu0_from_i1 ? i1_alu_op : i0_alu_op;
    wire [31:0] alu0_b     = alu0_use_i ? alu0_imm : (alu0_use_s ? {27'd0, alu0_shamt} : alu0_raw_b);
    wire [2:0]  alu0_br_ty = alu0_from_i1 ? i1_branch_type : i0_branch_type;
    wire [31:0] alu0_pc    = alu0_from_i1 ? pc1 : pc0;
    wire        alu0_rw    = alu0_from_i1 ? i1_reg_write : i0_reg_write;
    assign alu0_wb_rd      = alu0_from_i1 ? i1_rd : i0_rd;
    assign alu0_wb_we      = alu0_active && alu0_rw;

    alu_int u_alu_int0 (
        .a(alu0_a), .b(alu0_b), .alu_op(alu0_op), .result(alu0_result)
    );

    // Branch evaluation (always routed to ALU0)
    reg br_cond;
    always @(*) begin
        case (alu0_br_ty)
            `BR_BEQ:  br_cond = (alu0_a == alu0_raw_b);
            `BR_BNE:  br_cond = (alu0_a != alu0_raw_b);
            `BR_BGEZ: br_cond = (!alu0_a[31]);
            `BR_BLT:  br_cond = ($signed(alu0_a) < $signed(alu0_raw_b));
            `BR_JMP:  br_cond = 1'b1;
            default:  br_cond = 1'b0;
        endcase
    end
    wire ex_branch_taken   = alu0_active && (alu0_br_ty != `BR_NONE) && br_cond;
    wire ex_is_cond_branch = alu0_active && (alu0_br_ty != `BR_NONE) && (alu0_br_ty != `BR_JMP);
    wire [31:0] ex_branch_target = alu0_pc + 32'd4 + (alu0_imm << 2);

    // ALU 1
    wire alu1_from_i0 = issue0 && (i0_fu == FU_ALU1);
    wire alu1_from_i1 = issue1 && (i1_fu == FU_ALU1);
    wire alu1_active  = !halted && (alu1_from_i0 || alu1_from_i1);

    wire [31:0] alu1_a     = alu1_from_i1 ? i1_op_a : i0_op_a;
    wire [31:0] alu1_raw_b = alu1_from_i1 ? i1_op_b : i0_op_b;
    wire [31:0] alu1_imm   = alu1_from_i1 ? i1_imm_ext : i0_imm_ext;
    wire [4:0]  alu1_shamt = alu1_from_i1 ? i1_shamt : i0_shamt;
    wire        alu1_use_i = alu1_from_i1 ? i1_alu_src_imm : i0_alu_src_imm;
    wire        alu1_use_s = alu1_from_i1 ? i1_alu_use_shamt : i0_alu_use_shamt;
    wire [3:0]  alu1_op    = alu1_from_i1 ? i1_alu_op : i0_alu_op;
    wire [31:0] alu1_b     = alu1_use_i ? alu1_imm : (alu1_use_s ? {27'd0, alu1_shamt} : alu1_raw_b);
    wire        alu1_rw    = alu1_from_i1 ? i1_reg_write : i0_reg_write;
    assign alu1_wb_rd      = alu1_from_i1 ? i1_rd : i0_rd;
    assign alu1_wb_we      = alu1_active && alu1_rw;

    alu_int u_alu_int1 (
        .a(alu1_a), .b(alu1_b), .alu_op(alu1_op), .result(alu1_result)
    );

    // FP Pipe
    wire fp_from_i0 = issue0 && (i0_fu == FU_FPU);
    wire fp_from_i1 = issue1 && (i1_fu == FU_FPU);
    wire fp_in_valid = !halted && (fp_from_i0 || fp_from_i1);

    alu_fp_pipe #(
        .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)
    ) u_fp_pipe (
        .clk(clk), .rst(rst),
        .in_valid(fp_in_valid),
        .in_a    (fp_from_i1 ? i1_op_a  : i0_op_a),
        .in_b    (fp_from_i1 ? i1_op_b  : i0_op_b),
        .in_fp_op(fp_from_i1 ? i1_fp_op : i0_fp_op),
        .in_rd   (fp_from_i1 ? i1_rd    : i0_rd),
        .in_rd_id(fp_from_i1 ? i1_rd_id : i0_rd_id),
        .in_pc   (fp_from_i1 ? pc1      : pc0),
        .out_valid(fp_out_valid), .out_result(fp_out_result),
        .out_rd(fp_out_rd), .out_rd_id(fp_out_rd_id), .out_pc(fp_out_pc),
        .s1_valid(fp_s1_valid), .s1_rd_id(fp_s1_rd_id),
        .s2_valid(fp_s2_valid), .s2_rd_id(fp_s2_rd_id),
        .busy(fp_busy)
    );

    // LSU Pipe + external dmem u_dmem (preserves M1 testbench path dut.u_dmem.mem!)
    wire lsu_from_i0 = issue0 && (i0_fu == FU_LSU);
    wire lsu_from_i1 = issue1 && (i1_fu == FU_LSU);
    wire lsu_in_valid = !halted && (lsu_from_i0 || lsu_from_i1);

    wire        dmem_we;
    wire [31:0] dmem_addr, dmem_wdata, dmem_rdata;

    lsu_pipe #(
        .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)
    ) u_lsu_pipe (
        .clk(clk), .rst(rst),
        .in_valid     (lsu_in_valid),
        .in_mem_read  (lsu_from_i1 ? i1_mem_read  : i0_mem_read),
        .in_mem_write (lsu_from_i1 ? i1_mem_write : i0_mem_write),
        .in_reg_write (lsu_from_i1 ? i1_reg_write : i0_reg_write),
        .in_dst_is_fp (lsu_from_i1 ? i1_dst_is_fp : i0_dst_is_fp),
        .in_base      (lsu_from_i1 ? i1_op_a      : i0_op_a),
        .in_offset    (lsu_from_i1 ? i1_imm_ext   : i0_imm_ext),
        .in_store_data(lsu_from_i1 ? i1_op_b      : i0_op_b),
        .in_rd        (lsu_from_i1 ? i1_rd        : i0_rd),
        .in_rd_id     (lsu_from_i1 ? i1_rd_id     : i0_rd_id),
        .in_pc        (lsu_from_i1 ? pc1          : pc0),
        .dmem_we(dmem_we), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata),
        .out_valid(lsu_out_valid), .out_reg_write(lsu_out_reg_write), .out_dst_is_fp(lsu_out_dst_is_fp),
        .out_rdata(lsu_out_rdata), .out_rd(lsu_out_rd), .out_rd_id(lsu_out_rd_id), .out_pc(lsu_out_pc),
        .s1_valid(lsu_s1_valid), .s1_reg_write(lsu_s1_reg_write), .s1_rd_id(lsu_s1_rd_id),
        .busy(lsu_busy)
    );

    dmem #(
        .WORDS(DMEM_WORDS),
        .INIT_FILE(DMEM_FILE)
    ) u_dmem (
        .clk  (clk),
        .we   (dmem_we),
        .addr (dmem_addr),
        .wdata(dmem_wdata),
        .rdata(dmem_rdata)
    );

    // ------------------------------------------------------------------------
    // Debug Trace Assignments
    // ------------------------------------------------------------------------
    assign dbg_issue0       = !halted && issue0;
    assign dbg_issue1       = !halted && issue1;
    assign dbg_pc0          = pc0;
    assign dbg_pc1          = pc1;
    assign dbg_fu0          = i0_fu;
    assign dbg_fu1          = i1_fu;
    assign dbg_fp_wb_valid  = !halted && fp_out_valid;
    assign dbg_fp_wb_pc     = fp_out_pc;
    assign dbg_lsu_wb_valid = !halted && lsu_out_valid;
    assign dbg_lsu_wb_pc    = lsu_out_pc;
    assign dbg_stall_data   = !halted && stall_data;
    assign dbg_stall_struct = !halted && stall_struct;
    assign dbg_stall_inorder= !halted && w_stall_inorder;
    assign dbg_branch_taken = !halted && ex_branch_taken;

    // ------------------------------------------------------------------------
    // Sequential Fetch Buffer, HALT Drain & Performance Counters
    // ------------------------------------------------------------------------
    wire halt_at_slot0 = valid0 && i0_is_halt;
    wire halt_at_slot1 = issue0 && valid1 && i1_is_halt;
    wire fus_idle      = !fp_busy && !lsu_busy;

    wire [1:0] issued_this_cyc = (issue0 ? 2'd1 : 2'd0) + (issue1 ? 2'd1 : 2'd0);

    always @(posedge clk) begin
        if (rst) begin
            pc                      <= 32'd0;
            halted                  <= 1'b0;
            valid0                  <= 1'b0;
            valid1                  <= 1'b0;
            pc0                     <= 32'd0;
            pc1                     <= 32'd0;
            instr0                  <= `INSTR_NOP;
            instr1                  <= `INSTR_NOP;
            cycle_count             <= 32'd0;
            instr_committed         <= 32'd0;
            dual_issue_cycles       <= 32'd0;
            single_issue_cycles     <= 32'd0;
            stall_data_hazard       <= 32'd0;
            stall_structural        <= 32'd0;
            stall_branch_flush      <= 32'd0;
            stall_inorder_comp      <= 32'd0;
            branch_count            <= 32'd0;
            branch_mispredict_count <= 32'd0;
            war_detected_count      <= 32'd0;
            waw_stall_count         <= 32'd0;
            alu0_busy_cycles        <= 32'd0;
            alu1_busy_cycles        <= 32'd0;
            fpu_busy_cycles         <= 32'd0;
            lsu_busy_cycles         <= 32'd0;
        end else if (!halted) begin
            // --- Performance Counters ---
            cycle_count <= cycle_count + 32'd1;
            // In-order issue guarantees every issued non-HALT instr retires cleanly
            // (branches only flush younger wrong-path slots in IF/ID, never older FUs)
            instr_committed <= instr_committed + {30'd0, issued_this_cyc};

            if (issue0 && issue1)      dual_issue_cycles   <= dual_issue_cycles + 32'd1;
            else if (issue0)           single_issue_cycles <= single_issue_cycles + 32'd1;

            if (stall_data)            stall_data_hazard   <= stall_data_hazard + 32'd1;
            if (stall_struct)          stall_structural    <= stall_structural + 32'd1;
            if (w_stall_inorder)       stall_inorder_comp  <= stall_inorder_comp + 32'd1;
            if (flag_pair_war)         war_detected_count  <= war_detected_count + 32'd1;
            if (flag_waw_stall)        waw_stall_count     <= waw_stall_count + 32'd1;

            if (ex_branch_taken)       stall_branch_flush  <= stall_branch_flush + 32'd1;
            if (ex_is_cond_branch) begin
                branch_count <= branch_count + 32'd1;
                if (ex_branch_taken)
                    branch_mispredict_count <= branch_mispredict_count + 32'd1;
            end

            if (alu0_active)           alu0_busy_cycles    <= alu0_busy_cycles + 32'd1;
            if (alu1_active)           alu1_busy_cycles    <= alu1_busy_cycles + 32'd1;
            if (fp_in_valid || fp_busy) fpu_busy_cycles    <= fpu_busy_cycles + 32'd1;
            if (lsu_in_valid || lsu_busy) lsu_busy_cycles  <= lsu_busy_cycles + 32'd1;

            // --- Fetch Buffer & PC Update ---
            if (ex_branch_taken) begin
                pc     <= ex_branch_target;
                valid0 <= 1'b0;
                valid1 <= 1'b0;
                instr0 <= `INSTR_NOP;
                instr1 <= `INSTR_NOP;
            end else if (halt_at_slot0) begin
                valid1 <= 1'b0;
                instr1 <= `INSTR_NOP;
                if (fus_idle) begin
                    halted <= 1'b1;
                end
            end else if (halt_at_slot1) begin
                valid0 <= 1'b1;
                pc0    <= pc1;
                instr0 <= instr1;
                valid1 <= 1'b0;
                instr1 <= `INSTR_NOP;
            end else if (!valid0 && !valid1) begin
                valid0 <= 1'b1; pc0 <= pc;          instr0 <= imem_rdata0;
                valid1 <= 1'b1; pc1 <= pc + 32'd4;  instr1 <= imem_rdata1;
                pc     <= pc + 32'd8;
            end else if (issue0 && issue1) begin
                valid0 <= 1'b1; pc0 <= pc;          instr0 <= imem_rdata0;
                valid1 <= 1'b1; pc1 <= pc + 32'd4;  instr1 <= imem_rdata1;
                pc     <= pc + 32'd8;
            end else if (issue0) begin
                valid0 <= valid1; pc0 <= pc1;       instr0 <= instr1;
                valid1 <= 1'b1;   pc1 <= pc;        instr1 <= imem_rdata0;
                pc     <= pc + 32'd4;
            end
        end
    end
endmodule
