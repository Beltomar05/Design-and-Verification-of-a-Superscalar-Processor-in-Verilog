// ============================================================================
// tb_superscalar_m2.v -- Self-Checking Milestone 2 Testbench
// Tests Policy A (POLICY=0, UNIT_LATENCY_MODE=0),
//       Policy B (POLICY=1, UNIT_LATENCY_MODE=0), and
//       Course-Sheet Unit-Latency Mode (POLICY=0, UNIT_LATENCY_MODE=1).
// Emits cycle-by-cycle CSV traces for Policy A/B showcase & Sheet 4 Q1!
// ============================================================================
`timescale 1ns/1ps

module tb_superscalar_m2;
    reg clk;
    reg rst_pa, rst_pb, rst_u;

    // Policy A (realistic: Int=1, LSU=2, FP=3, in-order completion)
    wire pa_halted;
    wire [31:0] pa_pc, pa_cyc, pa_ret, pa_dual, pa_single;
    wire [31:0] pa_sd, pa_ss, pa_sb, pa_si, pa_br, pa_mp, pa_war, pa_waw;
    wire [31:0] pa_a0, pa_a1, pa_fp, pa_lsu;
    wire pa_d_i0, pa_d_i1, pa_d_fpv, pa_d_lsuv, pa_d_sd, pa_d_ss, pa_d_si, pa_d_br;
    wire [31:0] pa_d_pc0, pa_d_pc1, pa_d_fppc, pa_d_lsupc;
    wire [1:0] pa_d_fu0, pa_d_fu1;

    superscalar_cpu_m2 #(.POLICY(0), .UNIT_LATENCY_MODE(0)) dut_pa (
        .clk(clk), .rst(rst_pa), .halted(pa_halted), .pc_out(pa_pc),
        .cycle_count(pa_cyc), .instr_committed(pa_ret),
        .dual_issue_cycles(pa_dual), .single_issue_cycles(pa_single),
        .stall_data_hazard(pa_sd), .stall_structural(pa_ss),
        .stall_branch_flush(pa_sb), .stall_inorder_comp(pa_si),
        .branch_count(pa_br), .branch_mispredict_count(pa_mp),
        .war_detected_count(pa_war), .waw_stall_count(pa_waw),
        .alu0_busy_cycles(pa_a0), .alu1_busy_cycles(pa_a1),
        .fpu_busy_cycles(pa_fp), .lsu_busy_cycles(pa_lsu),
        .dbg_issue0(pa_d_i0), .dbg_issue1(pa_d_i1), .dbg_pc0(pa_d_pc0), .dbg_pc1(pa_d_pc1),
        .dbg_fu0(pa_d_fu0), .dbg_fu1(pa_d_fu1),
        .dbg_fp_wb_valid(pa_d_fpv), .dbg_fp_wb_pc(pa_d_fppc),
        .dbg_lsu_wb_valid(pa_d_lsuv), .dbg_lsu_wb_pc(pa_d_lsupc),
        .dbg_stall_data(pa_d_sd), .dbg_stall_struct(pa_d_ss),
        .dbg_stall_inorder(pa_d_si), .dbg_branch_taken(pa_d_br)
    );

    // Policy B (realistic: Int=1, LSU=2, FP=3, OUT-OF-ORDER completion)
    wire pb_halted;
    wire [31:0] pb_pc, pb_cyc, pb_ret, pb_dual, pb_single;
    wire [31:0] pb_sd, pb_ss, pb_sb, pb_si, pb_br, pb_mp, pb_war, pb_waw;
    wire [31:0] pb_a0, pb_a1, pb_fp, pb_lsu;
    wire pb_d_i0, pb_d_i1, pb_d_fpv, pb_d_lsuv, pb_d_sd, pb_d_ss, pb_d_si, pb_d_br;
    wire [31:0] pb_d_pc0, pb_d_pc1, pb_d_fppc, pb_d_lsupc;
    wire [1:0] pb_d_fu0, pb_d_fu1;

    superscalar_cpu_m2 #(.POLICY(1), .UNIT_LATENCY_MODE(0)) dut_pb (
        .clk(clk), .rst(rst_pb), .halted(pb_halted), .pc_out(pb_pc),
        .cycle_count(pb_cyc), .instr_committed(pb_ret),
        .dual_issue_cycles(pb_dual), .single_issue_cycles(pb_single),
        .stall_data_hazard(pb_sd), .stall_structural(pb_ss),
        .stall_branch_flush(pb_sb), .stall_inorder_comp(pb_si),
        .branch_count(pb_br), .branch_mispredict_count(pb_mp),
        .war_detected_count(pb_war), .waw_stall_count(pb_waw),
        .alu0_busy_cycles(pb_a0), .alu1_busy_cycles(pb_a1),
        .fpu_busy_cycles(pb_fp), .lsu_busy_cycles(pb_lsu),
        .dbg_issue0(pb_d_i0), .dbg_issue1(pb_d_i1), .dbg_pc0(pb_d_pc0), .dbg_pc1(pb_d_pc1),
        .dbg_fu0(pb_d_fu0), .dbg_fu1(pb_d_fu1),
        .dbg_fp_wb_valid(pb_d_fpv), .dbg_fp_wb_pc(pb_d_fppc),
        .dbg_lsu_wb_valid(pb_d_lsuv), .dbg_lsu_wb_pc(pb_d_lsupc),
        .dbg_stall_data(pb_d_sd), .dbg_stall_struct(pb_d_ss),
        .dbg_stall_inorder(pb_d_si), .dbg_branch_taken(pb_d_br)
    );

    // Course-Sheet Unit-Latency Mode (POLICY=0, UNIT_LATENCY_MODE=1)
    wire u_halted;
    wire [31:0] u_pc, u_cyc, u_ret, u_dual, u_single;
    wire [31:0] u_sd, u_ss, u_sb, u_si, u_br, u_mp, u_war, u_waw;
    wire [31:0] u_a0, u_a1, u_fp, u_lsu;
    wire u_d_i0, u_d_i1, u_d_fpv, u_d_lsuv, u_d_sd, u_d_ss, u_d_si, u_d_br;
    wire [31:0] u_d_pc0, u_d_pc1, u_d_fppc, u_d_lsupc;
    wire [1:0] u_d_fu0, u_d_fu1;

    superscalar_cpu_m2 #(.POLICY(0), .UNIT_LATENCY_MODE(1)) dut_u (
        .clk(clk), .rst(rst_u), .halted(u_halted), .pc_out(u_pc),
        .cycle_count(u_cyc), .instr_committed(u_ret),
        .dual_issue_cycles(u_dual), .single_issue_cycles(u_single),
        .stall_data_hazard(u_sd), .stall_structural(u_ss),
        .stall_branch_flush(u_sb), .stall_inorder_comp(u_si),
        .branch_count(u_br), .branch_mispredict_count(u_mp),
        .war_detected_count(u_war), .waw_stall_count(u_waw),
        .alu0_busy_cycles(u_a0), .alu1_busy_cycles(u_a1),
        .fpu_busy_cycles(u_fp), .lsu_busy_cycles(u_lsu),
        .dbg_issue0(u_d_i0), .dbg_issue1(u_d_i1), .dbg_pc0(u_d_pc0), .dbg_pc1(u_d_pc1),
        .dbg_fu0(u_d_fu0), .dbg_fu1(u_d_fu1),
        .dbg_fp_wb_valid(u_d_fpv), .dbg_fp_wb_pc(u_d_fppc),
        .dbg_lsu_wb_valid(u_d_lsuv), .dbg_lsu_wb_pc(u_d_lsupc),
        .dbg_stall_data(u_d_sd), .dbg_stall_struct(u_d_ss),
        .dbg_stall_inorder(u_d_si), .dbg_branch_taken(u_d_br)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer total_checks, passed_checks, failed_checks, errs, i;
    real cpi_v, ipc_v;

    task clear_all_mems;
        begin
            for (i = 0; i < 1024; i = i + 1) begin
                dut_pa.u_imem.mem[i] = 32'd0; dut_pa.u_dmem.mem[i] = 32'd0;
                dut_pb.u_imem.mem[i] = 32'd0; dut_pb.u_dmem.mem[i] = 32'd0;
                dut_u.u_imem.mem[i]  = 32'd0; dut_u.u_dmem.mem[i]  = 32'd0;
            end
        end
    endtask

    task run_pa;
        input integer max_cyc;
        input integer trace_csv;
        integer c;
        begin
            // reset only this DUT, so the others keep their final state for checking
            rst_pa = 1'b1;
            @(posedge clk); @(posedge clk); #1;
            rst_pa = 1'b0; c = 0;
            if (trace_csv) $display("CSV_PA,cycle,issue0,pc0,fu0,issue1,pc1,fu1,fp_wb_v,fp_wb_pc,lsu_wb_v,lsu_wb_pc,stall_data,stall_struct,stall_inorder,br_taken");
            while (!pa_halted && c < max_cyc) begin
                if (trace_csv)
                    $display("CSV_PA,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                        c, pa_d_i0, pa_d_pc0>>2, pa_d_fu0, pa_d_i1, pa_d_pc1>>2, pa_d_fu1,
                        pa_d_fpv, pa_d_fppc>>2, pa_d_lsuv, pa_d_lsupc>>2,
                        pa_d_sd, pa_d_ss, pa_d_si, pa_d_br);
                @(posedge clk); #1; c = c + 1;
            end
            if (!pa_halted) begin $display("  [FAIL] PA TIMEOUT"); errs = errs + 1; end
        end
    endtask

    task run_pb;
        input integer max_cyc;
        input integer trace_csv;
        integer c;
        begin
            // reset only this DUT, so the others keep their final state for checking
            rst_pb = 1'b1;
            @(posedge clk); @(posedge clk); #1;
            rst_pb = 1'b0; c = 0;
            if (trace_csv) $display("CSV_PB,cycle,issue0,pc0,fu0,issue1,pc1,fu1,fp_wb_v,fp_wb_pc,lsu_wb_v,lsu_wb_pc,stall_data,stall_struct,stall_inorder,br_taken");
            while (!pb_halted && c < max_cyc) begin
                if (trace_csv)
                    $display("CSV_PB,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                        c, pb_d_i0, pb_d_pc0>>2, pb_d_fu0, pb_d_i1, pb_d_pc1>>2, pb_d_fu1,
                        pb_d_fpv, pb_d_fppc>>2, pb_d_lsuv, pb_d_lsupc>>2,
                        pb_d_sd, pb_d_ss, pb_d_si, pb_d_br);
                @(posedge clk); #1; c = c + 1;
            end
            if (!pb_halted) begin $display("  [FAIL] PB TIMEOUT"); errs = errs + 1; end
        end
    endtask

    task run_unit;
        input integer max_cyc;
        input integer trace_csv;
        integer c;
        begin
            // reset only this DUT, so the others keep their final state for checking
            rst_u = 1'b1;
            @(posedge clk); @(posedge clk); #1;
            rst_u = 1'b0; c = 0;
            if (trace_csv) $display("CSV_UNIT,cycle,issue0,pc0,fu0,issue1,pc1,fu1,fp_wb_v,fp_wb_pc,lsu_wb_v,lsu_wb_pc,stall_data,stall_struct,stall_inorder,br_taken");
            while (!u_halted && c < max_cyc) begin
                if (trace_csv)
                    $display("CSV_UNIT,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                        c, u_d_i0, u_d_pc0>>2, u_d_fu0, u_d_i1, u_d_pc1>>2, u_d_fu1,
                        u_d_fpv, u_d_fppc>>2, u_d_lsuv, u_d_lsupc>>2,
                        u_d_sd, u_d_ss, u_d_si, u_d_br);
                @(posedge clk); #1; c = c + 1;
            end
            if (!u_halted) begin $display("  [FAIL] UNIT TIMEOUT"); errs = errs + 1; end
        end
    endtask

    task check_eq;
        input [511:0] lbl;
        input [31:0]  got;
        input [31:0]  exp;
        begin
            if (got !== exp) begin
                $display("  [FAIL] %0s: got 0x%08X, expected 0x%08X", lbl, got, exp);
                errs = errs + 1;
            end
        end
    endtask

    // ---- compact load / check helpers (keep the EDA Playground bundle < 100k chars)
    reg [511:0] lbl;
    task put_i(input integer a, input [31:0] v);
        begin dut_pa.u_imem.mem[a] = v; dut_pb.u_imem.mem[a] = v; dut_u.u_imem.mem[a] = v; end
    endtask
    task put_d(input integer a, input [31:0] v);
        begin dut_pa.u_dmem.mem[a] = v; dut_pb.u_dmem.mem[a] = v; dut_u.u_dmem.mem[a] = v; end
    endtask
    task chk_r(input integer r, input [31:0] v);   // integer register, Policy A and B
        begin
            $sformat(lbl, "PA R%0d", r); check_eq(lbl, dut_pa.u_irf.regs[r], v);
            $sformat(lbl, "PB R%0d", r); check_eq(lbl, dut_pb.u_irf.regs[r], v);
        end
    endtask
    task chk_f(input integer r, input [31:0] v);   // FP register, Policy A and B
        begin
            $sformat(lbl, "PA F%0d", r); check_eq(lbl, dut_pa.u_frf.regs[r], v);
            $sformat(lbl, "PB F%0d", r); check_eq(lbl, dut_pb.u_frf.regs[r], v);
        end
    endtask
    task chk_m(input integer a, input [31:0] v);   // data memory word, Policy A and B
        begin
            $sformat(lbl, "PA M[%0d]", a); check_eq(lbl, dut_pa.u_dmem.mem[a], v);
            $sformat(lbl, "PB M[%0d]", a); check_eq(lbl, dut_pb.u_dmem.mem[a], v);
        end
    endtask
    task chk_ur(input integer r, input [31:0] v);  // unit-latency DUT
        begin $sformat(lbl, "UN R%0d", r); check_eq(lbl, dut_u.u_irf.regs[r], v); end
    endtask
    task chk_uf(input integer r, input [31:0] v);
        begin $sformat(lbl, "UN F%0d", r); check_eq(lbl, dut_u.u_frf.regs[r], v); end
    endtask

    task print_metrics;
        input [127:0] tag;
        input [31:0] cyc, ret, dual, sgl, sd, ss, sb, si, war, waw, a0, a1, fp, lsu;
        begin
            cpi_v = (ret > 0) ? (cyc * 1.0 / ret) : 0.0;
            ipc_v = (cyc > 0) ? (ret * 1.0 / cyc) : 0.0;
            $display("  [%0s] cyc=%0d ret=%0d CPI=%.3f IPC=%.3f dual=%0d single=%0d st_data=%0d st_struct=%0d st_br=%0d st_iocomp=%0d war=%0d waw=%0d FU(a0=%0d,a1=%0d,fp=%0d,lsu=%0d)",
                tag, cyc, ret, cpi_v, ipc_v, dual, sgl, sd, ss, sb, si, war, waw, a0, a1, fp, lsu);
        end
    endtask

    task finish_test;
        input [511:0] name;
        begin
            total_checks = total_checks + 1;
            if (errs == 0) begin
                $display("  [PASS] %0s", name);
                passed_checks = passed_checks + 1;
            end else begin
                $display("  [FAIL] %0s (%0d errors)", name, errs);
                failed_checks = failed_checks + 1;
            end
        end
    endtask

    `include "m2_generated_tests.vh"

    initial begin
        $dumpfile("superscalar_m2.vcd");
        $dumpvars(0, tb_superscalar_m2);

        rst_pa = 1'b1; rst_pb = 1'b1; rst_u = 1'b1;
        total_checks = 0; passed_checks = 0; failed_checks = 0; errs = 0;

        run_all_m2_tests;

        $display("\n============================================================");
        $display("M2 DUAL-ISSUE SUMMARY: %0d/%0d PASSED, %0d FAILED",
                 passed_checks, total_checks, failed_checks);
        $display("============================================================");
        if (failed_checks != 0) $fatal(1, "M2 verification failed.");
        $finish;
    end
endmodule
