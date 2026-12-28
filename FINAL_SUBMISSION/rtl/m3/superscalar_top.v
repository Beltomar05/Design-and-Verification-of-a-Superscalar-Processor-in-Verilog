// ============================================================================
// superscalar_top.v -- One processor, three selectable issue/completion policies
// ----------------------------------------------------------------------------
// Project spec 3.3: "the issue policy can be selected (by a parameter or
// configuration input) and compared". This wrapper gives a single top-level
// module whose POLICY parameter selects the machine at elaboration time:
//
//   POLICY = 0 : Policy A -- in-order issue, in-order completion   (M2 core)
//   POLICY = 1 : Policy B -- in-order issue, out-of-order completion (M2 core)
//   POLICY = 2 : Policy C -- out-of-order issue and completion with register
//                renaming, reservation stations and a reorder buffer (M3 core)
//
// All three share the same ISA (ECE447-RISC32), the same M1 decoder, ALUs,
// FP unit and memories, and the same functional units (2 integer ALUs, 1 FP
// ALU, 1 load/store unit). Only the issue, completion and commit logic differs.
//
// Common ports are the ones every policy has. Policy-specific counters stay
// inside the selected core and are read hierarchically by the testbench:
//   g_pol.cpu.<counter>   (e.g. g_pol.cpu.stall_data_hazard for A/B,
//                          g_pol.cpu.dump_perf(f) for C)
// Memories: g_pol.cpu.u_imem.mem / g_pol.cpu.u_dmem.mem for every policy.
// ============================================================================
module superscalar_top #(
    parameter POLICY            = 2,    // 0 = A, 1 = B, 2 = C
    parameter UNIT_LATENCY_MODE = 0,    // 0: int 1 / load 2 / FP 3 cycles; 1: all 1 cycle
    parameter NUM_INT_ALUS      = 2,    // Policy C only (1, 2 or 4)
    parameter ROB_SIZE          = 16,   // Policy C only
    parameter WINDOW_SIZE       = 8,    // Policy C only
    parameter BTFN              = 1     // Policy C only: 1 backward-taken, 0 not-taken
) (
    input  wire        clk,
    input  wire        rst,
    output wire        halted,
    output wire [31:0] cycle_count,
    output wire [31:0] instr_committed
);
    generate
        if (POLICY == 0 || POLICY == 1) begin : g_pol
            // Unused M2 counter/debug outputs are left open on purpose.
            superscalar_cpu_m2 #(
                .POLICY(POLICY),
                .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)
            ) cpu (
                .clk(clk), .rst(rst), .halted(halted), .pc_out(),
                .cycle_count(cycle_count), .instr_committed(instr_committed),
                .dual_issue_cycles(), .single_issue_cycles(),
                .stall_data_hazard(), .stall_structural(),
                .stall_branch_flush(), .stall_inorder_comp(),
                .branch_count(), .branch_mispredict_count(),
                .war_detected_count(), .waw_stall_count(),
                .alu0_busy_cycles(), .alu1_busy_cycles(),
                .fpu_busy_cycles(), .lsu_busy_cycles(),
                .dbg_issue0(), .dbg_issue1(), .dbg_pc0(), .dbg_pc1(),
                .dbg_fu0(), .dbg_fu1(),
                .dbg_fp_wb_valid(), .dbg_fp_wb_pc(),
                .dbg_lsu_wb_valid(), .dbg_lsu_wb_pc(),
                .dbg_stall_data(), .dbg_stall_struct(),
                .dbg_stall_inorder(), .dbg_branch_taken()
            );
        end else begin : g_pol
            superscalar_cpu_m3 #(
                .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE),
                .NUM_INT_ALUS(NUM_INT_ALUS),
                .ROB_SIZE(ROB_SIZE),
                .WINDOW_SIZE(WINDOW_SIZE),
                .BTFN(BTFN)
            ) cpu (
                .clk(clk), .rst(rst), .halted(halted),
                .cycle_count(cycle_count), .instr_committed(instr_committed)
            );
        end
    endgenerate
endmodule
