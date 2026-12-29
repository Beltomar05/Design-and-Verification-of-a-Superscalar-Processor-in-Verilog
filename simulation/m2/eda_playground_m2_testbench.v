// ============================================================================
// EDA PLAYGROUND TESTBENCH BUNDLE -- Milestone 2 Self-Checking TB
// Paste into testbench.sv (Icarus Verilog 12.0, -Wall -g2012)
// ============================================================================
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
// Auto-generated by M2 outputs/scripts/run_m2.py -- DO NOT EDIT MANUALLY

task run_m2_t1_dual_int_alu;
    begin
        $display("\n=== [1/9] m2_t1_dual_int_alu: Independent Int ALU pairs (expects dual_issue_cycles > 0) ===");
        clear_all_mems;
        put_i(0, 32'h0840000A);
        put_i(1, 32'h08800014);
        put_i(2, 32'h08C0001E);
        put_i(3, 32'h09000028);
        put_i(4, 32'h05448000);
        put_i(5, 32'h058D0100);
        put_i(6, 32'h05C48200);
        put_i(7, 32'h060D0300);
        put_i(8, 32'h06449000);
        put_i(9, 32'h068D0400);
        put_i(10, 32'h06C40802);
        put_i(11, 32'h07100901);
        put_i(12, 32'hFC000000);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 12);
        check_eq("PB retired", pb_ret, 12);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'h0000000A);
        chk_r(2, 32'h00000014);
        chk_r(3, 32'h0000001E);
        chk_r(4, 32'h00000028);
        chk_r(5, 32'h0000001E);
        chk_r(6, 32'hFFFFFFF6);
        chk_r(7, 32'h00000000);
        chk_r(8, 32'h0000003E);
        chk_r(9, 32'h000000C8);
        chk_r(10, 32'h00000036);
        chk_r(11, 32'h00000028);
        chk_r(12, 32'h00000014);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end
        finish_test("m2_t1_dual_int_alu");
    end
endtask

task run_m2_t2_pair_hazards;
    begin
        $display("\n=== [2/9] m2_t2_pair_hazards: Intra-pair RAW, WAR, WAW, and structural conflicts (2x FP, 2x LSU) ===");
        clear_all_mems;
        put_i(0, 32'h08400005);
        put_i(1, 32'h08840003);
        put_i(2, 32'h04C84000);
        put_i(3, 32'h08800063);
        put_i(4, 32'h0900000B);
        put_i(5, 32'h09000016);
        put_i(6, 32'h0A800000);
        put_i(7, 32'h21680008);
        put_i(8, 32'h21A8000C);
        put_i(9, 32'h28280000);
        put_i(10, 32'h28680004);
        put_i(11, 32'h10804000);
        put_i(12, 32'h10C04200);
        put_i(13, 32'hFC000000);
        put_d(0, 32'h3FC00000);
        put_d(1, 32'h40000000);
        put_d(2, 32'h0000004D);
        put_d(3, 32'h00000058);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 13);
        check_eq("PB retired", pb_ret, 13);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'h00000005);
        chk_r(2, 32'h00000063);
        chk_r(3, 32'h0000000D);
        chk_r(4, 32'h00000016);
        chk_r(5, 32'h0000004D);
        chk_r(6, 32'h00000058);
        chk_r(7, 32'h00000000);
        chk_r(8, 32'h00000000);
        chk_r(9, 32'h00000000);
        chk_r(10, 32'h00000000);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h00000000);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        chk_f(0, 32'h3FC00000);
        chk_f(1, 32'h40000000);
        chk_f(2, 32'h40600000);
        chk_f(3, 32'h40400000);
        chk_f(4, 32'h00000000);
        chk_f(5, 32'h00000000);
        chk_f(6, 32'h00000000);
        chk_f(7, 32'h00000000);
        chk_f(8, 32'h00000000);
        chk_f(9, 32'h00000000);
        chk_f(10, 32'h00000000);
        chk_f(11, 32'h00000000);
        chk_f(12, 32'h00000000);
        chk_f(13, 32'h00000000);
        chk_f(14, 32'h00000000);
        chk_f(15, 32'h00000000);
        chk_m(0, 32'h3FC00000);
        chk_m(1, 32'h40000000);
        chk_m(2, 32'h0000004D);
        chk_m(3, 32'h00000058);
        if (pa_war == 0) begin $display("  [FAIL] expected war_detected_count > 0"); errs = errs + 1; end
        if (pb_waw == 0) begin $display("  [FAIL] expected waw_stall_count > 0"); errs = errs + 1; end
        if (pa_ss == 0) begin $display("  [FAIL] expected stall_structural > 0"); errs = errs + 1; end
        finish_test("m2_t2_pair_hazards");
    end
endtask

task run_m2_t3_policy_ab_mixed;
    begin
        $display("\n=== [3/9] m2_t3_policy_ab_mixed: Mixed FP(3c)+Int(1c)+WAW: proves Policy B < Policy A cycles & CSV trace ===");
        clear_all_mems;
        put_i(0, 32'h0840000A);
        put_i(1, 32'h08800004);
        put_i(2, 32'h0A800000);
        put_i(3, 32'h28280000);
        put_i(4, 32'h28680004);
        put_i(5, 32'h28A80008);
        put_i(6, 32'h10C04000);
        put_i(7, 32'h04C48000);
        put_i(8, 32'h05048100);
        put_i(9, 32'h054D1000);
        put_i(10, 32'h114C8200);
        put_i(11, 32'h11804000);
        put_i(12, 32'h29A8000C);
        put_i(13, 32'h2C294010);
        put_i(14, 32'h2C298014);
        put_i(15, 32'hFC000000);
        put_d(0, 32'h3FC00000);
        put_d(1, 32'h40100000);
        put_d(2, 32'h40400000);
        put_d(3, 32'h41180000);
        errs = 0;
        run_pa(4000, 1);
        run_pb(4000, 1);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 15);
        check_eq("PB retired", pb_ret, 15);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'h0000000A);
        chk_r(2, 32'h00000004);
        chk_r(3, 32'h0000000E);
        chk_r(4, 32'h00000006);
        chk_r(5, 32'h00000054);
        chk_r(6, 32'h00000000);
        chk_r(7, 32'h00000000);
        chk_r(8, 32'h00000000);
        chk_r(9, 32'h00000000);
        chk_r(10, 32'h00000000);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h00000000);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        chk_f(0, 32'h3FC00000);
        chk_f(1, 32'h40100000);
        chk_f(2, 32'h40400000);
        chk_f(3, 32'h40700000);
        chk_f(4, 32'h00000000);
        chk_f(5, 32'h41340000);
        chk_f(6, 32'h41180000);
        chk_f(7, 32'h00000000);
        chk_f(8, 32'h00000000);
        chk_f(9, 32'h00000000);
        chk_f(10, 32'h00000000);
        chk_f(11, 32'h00000000);
        chk_f(12, 32'h00000000);
        chk_f(13, 32'h00000000);
        chk_f(14, 32'h00000000);
        chk_f(15, 32'h00000000);
        chk_m(0, 32'h3FC00000);
        chk_m(1, 32'h40100000);
        chk_m(2, 32'h40400000);
        chk_m(3, 32'h41180000);
        chk_m(4, 32'h41340000);
        chk_m(5, 32'h41180000);
        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end
        if (!(pb_cyc < pa_cyc)) begin $display("  [FAIL] expected PB cycles (%0d) < PA cycles (%0d)", pb_cyc, pa_cyc); errs = errs + 1; end
        if (pa_si == 0) begin $display("  [FAIL] expected PA stall_inorder_comp > 0"); errs = errs + 1; end
        if (pb_waw == 0) begin $display("  [FAIL] expected waw_stall_count > 0"); errs = errs + 1; end
        finish_test("m2_t3_policy_ab_mixed");
    end
endtask

task run_m2_t4_sheet4_q1_dep12;
    begin
        $display("\n=== [4/9] m2_t4_sheet4_q1_dep12: Official Sheet 4 Q1 12-instr dependency test (PA, PB, and UNIT_LATENCY_MODE=1) ===");
        clear_all_mems;
        put_i(0, 32'h0B400320);
        put_i(1, 32'h20740000);
        put_i(2, 32'h21340004);
        put_i(3, 32'h21F40008);
        put_i(4, 32'h2274000C);
        put_i(5, 32'h23B40010);
        put_i(6, 32'h29F40014);
        put_i(7, 32'h2AF40018);
        put_i(8, 32'h2BB4001C);
        put_i(9, 32'h0511C000);
        put_i(10, 32'h117AC000);
        put_i(11, 32'h0C900002);
        put_i(12, 32'h094BFFFD);
        put_i(13, 32'h1295C000);
        put_i(14, 32'h08D3FFFB);
        put_i(15, 32'h07CC4000);
        put_i(16, 32'h13294200);
        put_i(17, 32'h06BE4000);
        put_i(18, 32'h05AA4000);
        put_i(19, 32'h0A380008);
        put_i(20, 32'h0B23FFFF);
        put_i(21, 32'hFC000000);
        put_d(200, 32'h0000000A);
        put_d(201, 32'h00000006);
        put_d(202, 32'h00000003);
        put_d(203, 32'h00000005);
        put_d(204, 32'h00000014);
        put_d(205, 32'h40200000);
        put_d(206, 32'h40800000);
        put_d(207, 32'h3FC00000);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 21);
        check_eq("PB retired", pb_ret, 21);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'h0000000A);
        chk_r(2, 32'h00000012);
        chk_r(3, 32'h00000004);
        chk_r(4, 32'h00000009);
        chk_r(5, 32'h0000000F);
        chk_r(6, 32'h00000018);
        chk_r(7, 32'h00000003);
        chk_r(8, 32'h0000001C);
        chk_r(9, 32'h00000005);
        chk_r(10, 32'h00000013);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h0000001B);
        chk_r(13, 32'h00000320);
        chk_r(14, 32'h00000014);
        chk_r(15, 32'h0000000E);
        chk_f(0, 32'h00000000);
        chk_f(1, 32'h00000000);
        chk_f(2, 32'h00000000);
        chk_f(3, 32'h00000000);
        chk_f(4, 32'h00000000);
        chk_f(5, 32'h40B00000);
        chk_f(6, 32'h00000000);
        chk_f(7, 32'h40200000);
        chk_f(8, 32'h00000000);
        chk_f(9, 32'h00000000);
        chk_f(10, 32'h41000000);
        chk_f(11, 32'h40800000);
        chk_f(12, 32'h42300000);
        chk_f(13, 32'h00000000);
        chk_f(14, 32'h3FC00000);
        chk_f(15, 32'h00000000);
        chk_m(200, 32'h0000000A);
        chk_m(201, 32'h00000006);
        chk_m(202, 32'h00000003);
        chk_m(203, 32'h00000005);
        chk_m(204, 32'h00000014);
        chk_m(205, 32'h40200000);
        chk_m(206, 32'h40800000);
        chk_m(207, 32'h3FC00000);
        run_unit(4000, 1);
        print_metrics("UN", u_cyc, u_ret, u_dual, u_single, u_sd, u_ss, u_sb, u_si, u_war, u_waw, u_a0, u_a1, u_fp, u_lsu);
        check_eq("UN retired", u_ret, 21);
        chk_ur(0, 32'h00000000);
        chk_ur(1, 32'h0000000A);
        chk_ur(2, 32'h00000012);
        chk_ur(3, 32'h00000004);
        chk_ur(4, 32'h00000009);
        chk_ur(5, 32'h0000000F);
        chk_ur(6, 32'h00000018);
        chk_ur(7, 32'h00000003);
        chk_ur(8, 32'h0000001C);
        chk_ur(9, 32'h00000005);
        chk_ur(10, 32'h00000013);
        chk_ur(11, 32'h00000000);
        chk_ur(12, 32'h0000001B);
        chk_ur(13, 32'h00000320);
        chk_ur(14, 32'h00000014);
        chk_ur(15, 32'h0000000E);
        chk_uf(5, 32'h40B00000);
        chk_uf(7, 32'h40200000);
        chk_uf(10, 32'h41000000);
        chk_uf(11, 32'h40800000);
        chk_uf(12, 32'h42300000);
        chk_uf(14, 32'h3FC00000);
        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end
        finish_test("m2_t4_sheet4_q1_dep12");
    end
endtask

task run_m2_t5_branches_and_flush;
    begin
        $display("\n=== [5/9] m2_t5_branches_and_flush: Branches, JMP, shadow-slot poison & HALT flush under dual-issue ===");
        clear_all_mems;
        put_i(0, 32'h08400005);
        put_i(1, 32'h08800005);
        put_i(2, 32'h08C3FFFE);
        put_i(3, 32'h40048002);
        put_i(4, 32'hFC000000);
        put_i(5, 32'h0A8003E7);
        put_i(6, 32'h09000001);
        put_i(7, 32'h4004C00B);
        put_i(8, 32'h09400002);
        put_i(9, 32'h4404C001);
        put_i(10, 32'h0AC00378);
        put_i(11, 32'h480C0007);
        put_i(12, 32'h48040001);
        put_i(13, 32'h0B40029A);
        put_i(14, 32'h4C0C4001);
        put_i(15, 32'h0B80022B);
        put_i(16, 32'h4C04C002);
        put_i(17, 32'h60000002);
        put_i(18, 32'h0BC001BC);
        put_i(19, 32'h0A4004D2);
        put_i(20, 32'h0980002A);
        put_i(21, 32'hFC000000);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 14);
        check_eq("PB retired", pb_ret, 14);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'h00000005);
        chk_r(2, 32'h00000005);
        chk_r(3, 32'hFFFFFFFE);
        chk_r(4, 32'h00000001);
        chk_r(5, 32'h00000002);
        chk_r(6, 32'h0000002A);
        chk_r(7, 32'h00000000);
        chk_r(8, 32'h00000000);
        chk_r(9, 32'h00000000);
        chk_r(10, 32'h00000000);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h00000000);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end
        finish_test("m2_t5_branches_and_flush");
    end
endtask

task run_m2_t6_bubble_sort_lec;
    begin
        $display("\n=== [6/9] m2_t6_bubble_sort_lec: Official Lecture 4 Slides 20-25 Bubble-Sort (unrenamed R3, 8 elems) ===");
        clear_all_mems;
        put_i(0, 32'h0A800007);
        put_i(1, 32'h09800000);
        put_i(2, 32'h09000007);
        put_i(3, 32'h09C00000);
        put_i(4, 32'h08DC0000);
        put_i(5, 32'h220C0000);
        put_i(6, 32'h08CC0004);
        put_i(7, 32'h224C0000);
        put_i(8, 32'h4C224006);
        put_i(9, 32'h40224005);
        put_i(10, 32'h08DC0000);
        put_i(11, 32'h240E4000);
        put_i(12, 32'h08CC0004);
        put_i(13, 32'h240E0000);
        put_i(14, 32'h09540001);
        put_i(15, 32'h09980001);
        put_i(16, 32'h09DC0004);
        put_i(17, 32'h4C193FF2);
        put_i(18, 32'h0AABFFFF);
        put_i(19, 32'h44283FED);
        put_i(20, 32'hFC000000);
        put_d(0, 32'h0000002A);
        put_d(1, 32'h00000007);
        put_d(2, 32'h00000013);
        put_d(3, 32'h00000003);
        put_d(4, 32'h00000058);
        put_d(5, 32'h0000000C);
        put_d(6, 32'h00000037);
        put_d(7, 32'h00000001);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 524);
        check_eq("PB retired", pb_ret, 524);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'h00000000);
        chk_r(2, 32'h00000000);
        chk_r(3, 32'h0000001C);
        chk_r(4, 32'h00000007);
        chk_r(5, 32'h00000010);
        chk_r(6, 32'h00000007);
        chk_r(7, 32'h0000001C);
        chk_r(8, 32'h00000037);
        chk_r(9, 32'h00000058);
        chk_r(10, 32'h00000000);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h00000000);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        chk_m(0, 32'h00000001);
        chk_m(1, 32'h00000003);
        chk_m(2, 32'h00000007);
        chk_m(3, 32'h0000000C);
        chk_m(4, 32'h00000013);
        chk_m(5, 32'h0000002A);
        chk_m(6, 32'h00000037);
        chk_m(7, 32'h00000058);
        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end
        finish_test("m2_t6_bubble_sort_lec");
    end
endtask

task run_m2_t7_array64_plain;
    begin
        $display("\n=== [7/9] m2_t7_array64_plain: Official 64-elem FP Array Loop (plain) ===");
        clear_all_mems;
        put_i(0, 32'h08800320);
        put_i(1, 32'h28880000);
        put_i(2, 32'h084000FC);
        put_i(3, 32'h28040000);
        put_i(4, 32'h11008000);
        put_i(5, 32'h2C050000);
        put_i(6, 32'h0847FFFC);
        put_i(7, 32'h48043FFB);
        put_i(8, 32'hFC000000);
        put_d(0, 32'h3F000000);
        put_d(1, 32'h3F800000);
        put_d(2, 32'h3FC00000);
        put_d(3, 32'h40000000);
        put_d(4, 32'h40200000);
        put_d(5, 32'h40400000);
        put_d(6, 32'h40600000);
        put_d(7, 32'h40800000);
        put_d(8, 32'h40900000);
        put_d(9, 32'h40A00000);
        put_d(10, 32'h40B00000);
        put_d(11, 32'h40C00000);
        put_d(12, 32'h40D00000);
        put_d(13, 32'h40E00000);
        put_d(14, 32'h40F00000);
        put_d(15, 32'h41000000);
        put_d(16, 32'h41080000);
        put_d(17, 32'h41100000);
        put_d(18, 32'h41180000);
        put_d(19, 32'h41200000);
        put_d(20, 32'h41280000);
        put_d(21, 32'h41300000);
        put_d(22, 32'h41380000);
        put_d(23, 32'h41400000);
        put_d(24, 32'h41480000);
        put_d(25, 32'h41500000);
        put_d(26, 32'h41580000);
        put_d(27, 32'h41600000);
        put_d(28, 32'h41680000);
        put_d(29, 32'h41700000);
        put_d(30, 32'h41780000);
        put_d(31, 32'h41800000);
        put_d(32, 32'h41840000);
        put_d(33, 32'h41880000);
        put_d(34, 32'h418C0000);
        put_d(35, 32'h41900000);
        put_d(36, 32'h41940000);
        put_d(37, 32'h41980000);
        put_d(38, 32'h419C0000);
        put_d(39, 32'h41A00000);
        put_d(40, 32'h41A40000);
        put_d(41, 32'h41A80000);
        put_d(42, 32'h41AC0000);
        put_d(43, 32'h41B00000);
        put_d(44, 32'h41B40000);
        put_d(45, 32'h41B80000);
        put_d(46, 32'h41BC0000);
        put_d(47, 32'h41C00000);
        put_d(48, 32'h41C40000);
        put_d(49, 32'h41C80000);
        put_d(50, 32'h41CC0000);
        put_d(51, 32'h41D00000);
        put_d(52, 32'h41D40000);
        put_d(53, 32'h41D80000);
        put_d(54, 32'h41DC0000);
        put_d(55, 32'h41E00000);
        put_d(56, 32'h41E40000);
        put_d(57, 32'h41E80000);
        put_d(58, 32'h41EC0000);
        put_d(59, 32'h41F00000);
        put_d(60, 32'h41F40000);
        put_d(61, 32'h41F80000);
        put_d(62, 32'h41FC0000);
        put_d(63, 32'h42000000);
        put_d(200, 32'h40200000);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 323);
        check_eq("PB retired", pb_ret, 323);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'hFFFFFFFC);
        chk_r(2, 32'h00000320);
        chk_r(3, 32'h00000000);
        chk_r(4, 32'h00000000);
        chk_r(5, 32'h00000000);
        chk_r(6, 32'h00000000);
        chk_r(7, 32'h00000000);
        chk_r(8, 32'h00000000);
        chk_r(9, 32'h00000000);
        chk_r(10, 32'h00000000);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h00000000);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        chk_f(0, 32'h3F000000);
        chk_f(2, 32'h40200000);
        chk_f(4, 32'h40400000);
        chk_m(0, 32'h40400000);
        chk_m(1, 32'h40600000);
        chk_m(2, 32'h40800000);
        chk_m(3, 32'h40900000);
        chk_m(4, 32'h40A00000);
        chk_m(5, 32'h40B00000);
        chk_m(6, 32'h40C00000);
        chk_m(7, 32'h40D00000);
        chk_m(8, 32'h40E00000);
        chk_m(9, 32'h40F00000);
        chk_m(10, 32'h41000000);
        chk_m(11, 32'h41080000);
        chk_m(12, 32'h41100000);
        chk_m(13, 32'h41180000);
        chk_m(14, 32'h41200000);
        chk_m(15, 32'h41280000);
        chk_m(16, 32'h41300000);
        chk_m(17, 32'h41380000);
        chk_m(18, 32'h41400000);
        chk_m(19, 32'h41480000);
        chk_m(20, 32'h41500000);
        chk_m(21, 32'h41580000);
        chk_m(22, 32'h41600000);
        chk_m(23, 32'h41680000);
        chk_m(24, 32'h41700000);
        chk_m(25, 32'h41780000);
        chk_m(26, 32'h41800000);
        chk_m(27, 32'h41840000);
        chk_m(28, 32'h41880000);
        chk_m(29, 32'h418C0000);
        chk_m(30, 32'h41900000);
        chk_m(31, 32'h41940000);
        chk_m(32, 32'h41980000);
        chk_m(33, 32'h419C0000);
        chk_m(34, 32'h41A00000);
        chk_m(35, 32'h41A40000);
        chk_m(36, 32'h41A80000);
        chk_m(37, 32'h41AC0000);
        chk_m(38, 32'h41B00000);
        chk_m(39, 32'h41B40000);
        chk_m(40, 32'h41B80000);
        chk_m(41, 32'h41BC0000);
        chk_m(42, 32'h41C00000);
        chk_m(43, 32'h41C40000);
        chk_m(44, 32'h41C80000);
        chk_m(45, 32'h41CC0000);
        chk_m(46, 32'h41D00000);
        chk_m(47, 32'h41D40000);
        chk_m(48, 32'h41D80000);
        chk_m(49, 32'h41DC0000);
        chk_m(50, 32'h41E00000);
        chk_m(51, 32'h41E40000);
        chk_m(52, 32'h41E80000);
        chk_m(53, 32'h41EC0000);
        chk_m(54, 32'h41F00000);
        chk_m(55, 32'h41F40000);
        chk_m(56, 32'h41F80000);
        chk_m(57, 32'h41FC0000);
        chk_m(58, 32'h42000000);
        chk_m(59, 32'h42020000);
        chk_m(60, 32'h42040000);
        chk_m(61, 32'h42060000);
        chk_m(62, 32'h42080000);
        chk_m(63, 32'h420A0000);
        finish_test("m2_t7_array64_plain");
    end
endtask

task run_m2_t8_array64_unroll2;
    begin
        $display("\n=== [8/9] m2_t8_array64_unroll2: Official 64-elem FP Array Loop (unrolled x2, renamed) ===");
        clear_all_mems;
        put_i(0, 32'h08800320);
        put_i(1, 32'h28880000);
        put_i(2, 32'h084000FC);
        put_i(3, 32'h28040000);
        put_i(4, 32'h2987FFFC);
        put_i(5, 32'h11008000);
        put_i(6, 32'h12188000);
        put_i(7, 32'h2C050000);
        put_i(8, 32'h2C063FFC);
        put_i(9, 32'h0847FFF8);
        put_i(10, 32'h48043FF8);
        put_i(11, 32'hFC000000);
        put_d(0, 32'h3F000000);
        put_d(1, 32'h3F800000);
        put_d(2, 32'h3FC00000);
        put_d(3, 32'h40000000);
        put_d(4, 32'h40200000);
        put_d(5, 32'h40400000);
        put_d(6, 32'h40600000);
        put_d(7, 32'h40800000);
        put_d(8, 32'h40900000);
        put_d(9, 32'h40A00000);
        put_d(10, 32'h40B00000);
        put_d(11, 32'h40C00000);
        put_d(12, 32'h40D00000);
        put_d(13, 32'h40E00000);
        put_d(14, 32'h40F00000);
        put_d(15, 32'h41000000);
        put_d(16, 32'h41080000);
        put_d(17, 32'h41100000);
        put_d(18, 32'h41180000);
        put_d(19, 32'h41200000);
        put_d(20, 32'h41280000);
        put_d(21, 32'h41300000);
        put_d(22, 32'h41380000);
        put_d(23, 32'h41400000);
        put_d(24, 32'h41480000);
        put_d(25, 32'h41500000);
        put_d(26, 32'h41580000);
        put_d(27, 32'h41600000);
        put_d(28, 32'h41680000);
        put_d(29, 32'h41700000);
        put_d(30, 32'h41780000);
        put_d(31, 32'h41800000);
        put_d(32, 32'h41840000);
        put_d(33, 32'h41880000);
        put_d(34, 32'h418C0000);
        put_d(35, 32'h41900000);
        put_d(36, 32'h41940000);
        put_d(37, 32'h41980000);
        put_d(38, 32'h419C0000);
        put_d(39, 32'h41A00000);
        put_d(40, 32'h41A40000);
        put_d(41, 32'h41A80000);
        put_d(42, 32'h41AC0000);
        put_d(43, 32'h41B00000);
        put_d(44, 32'h41B40000);
        put_d(45, 32'h41B80000);
        put_d(46, 32'h41BC0000);
        put_d(47, 32'h41C00000);
        put_d(48, 32'h41C40000);
        put_d(49, 32'h41C80000);
        put_d(50, 32'h41CC0000);
        put_d(51, 32'h41D00000);
        put_d(52, 32'h41D40000);
        put_d(53, 32'h41D80000);
        put_d(54, 32'h41DC0000);
        put_d(55, 32'h41E00000);
        put_d(56, 32'h41E40000);
        put_d(57, 32'h41E80000);
        put_d(58, 32'h41EC0000);
        put_d(59, 32'h41F00000);
        put_d(60, 32'h41F40000);
        put_d(61, 32'h41F80000);
        put_d(62, 32'h41FC0000);
        put_d(63, 32'h42000000);
        put_d(200, 32'h40200000);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 259);
        check_eq("PB retired", pb_ret, 259);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'hFFFFFFFC);
        chk_r(2, 32'h00000320);
        chk_r(3, 32'h00000000);
        chk_r(4, 32'h00000000);
        chk_r(5, 32'h00000000);
        chk_r(6, 32'h00000000);
        chk_r(7, 32'h00000000);
        chk_r(8, 32'h00000000);
        chk_r(9, 32'h00000000);
        chk_r(10, 32'h00000000);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h00000000);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        chk_f(0, 32'h3F800000);
        chk_f(2, 32'h40200000);
        chk_f(4, 32'h40600000);
        chk_f(6, 32'h3F000000);
        chk_f(8, 32'h40400000);
        chk_m(0, 32'h40400000);
        chk_m(1, 32'h40600000);
        chk_m(2, 32'h40800000);
        chk_m(3, 32'h40900000);
        chk_m(4, 32'h40A00000);
        chk_m(5, 32'h40B00000);
        chk_m(6, 32'h40C00000);
        chk_m(7, 32'h40D00000);
        chk_m(8, 32'h40E00000);
        chk_m(9, 32'h40F00000);
        chk_m(10, 32'h41000000);
        chk_m(11, 32'h41080000);
        chk_m(12, 32'h41100000);
        chk_m(13, 32'h41180000);
        chk_m(14, 32'h41200000);
        chk_m(15, 32'h41280000);
        chk_m(16, 32'h41300000);
        chk_m(17, 32'h41380000);
        chk_m(18, 32'h41400000);
        chk_m(19, 32'h41480000);
        chk_m(20, 32'h41500000);
        chk_m(21, 32'h41580000);
        chk_m(22, 32'h41600000);
        chk_m(23, 32'h41680000);
        chk_m(24, 32'h41700000);
        chk_m(25, 32'h41780000);
        chk_m(26, 32'h41800000);
        chk_m(27, 32'h41840000);
        chk_m(28, 32'h41880000);
        chk_m(29, 32'h418C0000);
        chk_m(30, 32'h41900000);
        chk_m(31, 32'h41940000);
        chk_m(32, 32'h41980000);
        chk_m(33, 32'h419C0000);
        chk_m(34, 32'h41A00000);
        chk_m(35, 32'h41A40000);
        chk_m(36, 32'h41A80000);
        chk_m(37, 32'h41AC0000);
        chk_m(38, 32'h41B00000);
        chk_m(39, 32'h41B40000);
        chk_m(40, 32'h41B80000);
        chk_m(41, 32'h41BC0000);
        chk_m(42, 32'h41C00000);
        chk_m(43, 32'h41C40000);
        chk_m(44, 32'h41C80000);
        chk_m(45, 32'h41CC0000);
        chk_m(46, 32'h41D00000);
        chk_m(47, 32'h41D40000);
        chk_m(48, 32'h41D80000);
        chk_m(49, 32'h41DC0000);
        chk_m(50, 32'h41E00000);
        chk_m(51, 32'h41E40000);
        chk_m(52, 32'h41E80000);
        chk_m(53, 32'h41EC0000);
        chk_m(54, 32'h41F00000);
        chk_m(55, 32'h41F40000);
        chk_m(56, 32'h41F80000);
        chk_m(57, 32'h41FC0000);
        chk_m(58, 32'h42000000);
        chk_m(59, 32'h42020000);
        chk_m(60, 32'h42040000);
        chk_m(61, 32'h42060000);
        chk_m(62, 32'h42080000);
        chk_m(63, 32'h420A0000);
        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end
        finish_test("m2_t8_array64_unroll2");
    end
endtask

task run_m2_t9_array64_unroll4;
    begin
        $display("\n=== [9/9] m2_t9_array64_unroll4: Official 64-elem FP Array Loop (unrolled x4, renamed F0..F15) ===");
        clear_all_mems;
        put_i(0, 32'h08800320);
        put_i(1, 32'h28880000);
        put_i(2, 32'h084000FC);
        put_i(3, 32'h28040000);
        put_i(4, 32'h2987FFFC);
        put_i(5, 32'h2A87FFF8);
        put_i(6, 32'h2B87FFF4);
        put_i(7, 32'h11008000);
        put_i(8, 32'h12188000);
        put_i(9, 32'h13288000);
        put_i(10, 32'h13F88000);
        put_i(11, 32'h2C050000);
        put_i(12, 32'h2C063FFC);
        put_i(13, 32'h2C073FF8);
        put_i(14, 32'h2C07FFF4);
        put_i(15, 32'h0847FFF0);
        put_i(16, 32'h48043FF2);
        put_i(17, 32'hFC000000);
        put_d(0, 32'h3F000000);
        put_d(1, 32'h3F800000);
        put_d(2, 32'h3FC00000);
        put_d(3, 32'h40000000);
        put_d(4, 32'h40200000);
        put_d(5, 32'h40400000);
        put_d(6, 32'h40600000);
        put_d(7, 32'h40800000);
        put_d(8, 32'h40900000);
        put_d(9, 32'h40A00000);
        put_d(10, 32'h40B00000);
        put_d(11, 32'h40C00000);
        put_d(12, 32'h40D00000);
        put_d(13, 32'h40E00000);
        put_d(14, 32'h40F00000);
        put_d(15, 32'h41000000);
        put_d(16, 32'h41080000);
        put_d(17, 32'h41100000);
        put_d(18, 32'h41180000);
        put_d(19, 32'h41200000);
        put_d(20, 32'h41280000);
        put_d(21, 32'h41300000);
        put_d(22, 32'h41380000);
        put_d(23, 32'h41400000);
        put_d(24, 32'h41480000);
        put_d(25, 32'h41500000);
        put_d(26, 32'h41580000);
        put_d(27, 32'h41600000);
        put_d(28, 32'h41680000);
        put_d(29, 32'h41700000);
        put_d(30, 32'h41780000);
        put_d(31, 32'h41800000);
        put_d(32, 32'h41840000);
        put_d(33, 32'h41880000);
        put_d(34, 32'h418C0000);
        put_d(35, 32'h41900000);
        put_d(36, 32'h41940000);
        put_d(37, 32'h41980000);
        put_d(38, 32'h419C0000);
        put_d(39, 32'h41A00000);
        put_d(40, 32'h41A40000);
        put_d(41, 32'h41A80000);
        put_d(42, 32'h41AC0000);
        put_d(43, 32'h41B00000);
        put_d(44, 32'h41B40000);
        put_d(45, 32'h41B80000);
        put_d(46, 32'h41BC0000);
        put_d(47, 32'h41C00000);
        put_d(48, 32'h41C40000);
        put_d(49, 32'h41C80000);
        put_d(50, 32'h41CC0000);
        put_d(51, 32'h41D00000);
        put_d(52, 32'h41D40000);
        put_d(53, 32'h41D80000);
        put_d(54, 32'h41DC0000);
        put_d(55, 32'h41E00000);
        put_d(56, 32'h41E40000);
        put_d(57, 32'h41E80000);
        put_d(58, 32'h41EC0000);
        put_d(59, 32'h41F00000);
        put_d(60, 32'h41F40000);
        put_d(61, 32'h41F80000);
        put_d(62, 32'h41FC0000);
        put_d(63, 32'h42000000);
        put_d(200, 32'h40200000);
        errs = 0;
        run_pa(4000, 0);
        run_pb(4000, 0);
        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);
        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);
        check_eq("PA retired", pa_ret, 227);
        check_eq("PB retired", pb_ret, 227);
        chk_r(0, 32'h00000000);
        chk_r(1, 32'hFFFFFFFC);
        chk_r(2, 32'h00000320);
        chk_r(3, 32'h00000000);
        chk_r(4, 32'h00000000);
        chk_r(5, 32'h00000000);
        chk_r(6, 32'h00000000);
        chk_r(7, 32'h00000000);
        chk_r(8, 32'h00000000);
        chk_r(9, 32'h00000000);
        chk_r(10, 32'h00000000);
        chk_r(11, 32'h00000000);
        chk_r(12, 32'h00000000);
        chk_r(13, 32'h00000000);
        chk_r(14, 32'h00000000);
        chk_r(15, 32'h00000000);
        chk_f(0, 32'h40000000);
        chk_f(2, 32'h40200000);
        chk_f(4, 32'h40900000);
        chk_f(6, 32'h3FC00000);
        chk_f(8, 32'h40800000);
        chk_f(10, 32'h3F800000);
        chk_f(12, 32'h40600000);
        chk_f(14, 32'h3F000000);
        chk_f(15, 32'h40400000);
        chk_m(0, 32'h40400000);
        chk_m(1, 32'h40600000);
        chk_m(2, 32'h40800000);
        chk_m(3, 32'h40900000);
        chk_m(4, 32'h40A00000);
        chk_m(5, 32'h40B00000);
        chk_m(6, 32'h40C00000);
        chk_m(7, 32'h40D00000);
        chk_m(8, 32'h40E00000);
        chk_m(9, 32'h40F00000);
        chk_m(10, 32'h41000000);
        chk_m(11, 32'h41080000);
        chk_m(12, 32'h41100000);
        chk_m(13, 32'h41180000);
        chk_m(14, 32'h41200000);
        chk_m(15, 32'h41280000);
        chk_m(16, 32'h41300000);
        chk_m(17, 32'h41380000);
        chk_m(18, 32'h41400000);
        chk_m(19, 32'h41480000);
        chk_m(20, 32'h41500000);
        chk_m(21, 32'h41580000);
        chk_m(22, 32'h41600000);
        chk_m(23, 32'h41680000);
        chk_m(24, 32'h41700000);
        chk_m(25, 32'h41780000);
        chk_m(26, 32'h41800000);
        chk_m(27, 32'h41840000);
        chk_m(28, 32'h41880000);
        chk_m(29, 32'h418C0000);
        chk_m(30, 32'h41900000);
        chk_m(31, 32'h41940000);
        chk_m(32, 32'h41980000);
        chk_m(33, 32'h419C0000);
        chk_m(34, 32'h41A00000);
        chk_m(35, 32'h41A40000);
        chk_m(36, 32'h41A80000);
        chk_m(37, 32'h41AC0000);
        chk_m(38, 32'h41B00000);
        chk_m(39, 32'h41B40000);
        chk_m(40, 32'h41B80000);
        chk_m(41, 32'h41BC0000);
        chk_m(42, 32'h41C00000);
        chk_m(43, 32'h41C40000);
        chk_m(44, 32'h41C80000);
        chk_m(45, 32'h41CC0000);
        chk_m(46, 32'h41D00000);
        chk_m(47, 32'h41D40000);
        chk_m(48, 32'h41D80000);
        chk_m(49, 32'h41DC0000);
        chk_m(50, 32'h41E00000);
        chk_m(51, 32'h41E40000);
        chk_m(52, 32'h41E80000);
        chk_m(53, 32'h41EC0000);
        chk_m(54, 32'h41F00000);
        chk_m(55, 32'h41F40000);
        chk_m(56, 32'h41F80000);
        chk_m(57, 32'h41FC0000);
        chk_m(58, 32'h42000000);
        chk_m(59, 32'h42020000);
        chk_m(60, 32'h42040000);
        chk_m(61, 32'h42060000);
        chk_m(62, 32'h42080000);
        chk_m(63, 32'h420A0000);
        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end
        finish_test("m2_t9_array64_unroll4");
    end
endtask

task run_all_m2_tests;
    begin
        run_m2_t1_dual_int_alu;
        run_m2_t2_pair_hazards;
        run_m2_t3_policy_ab_mixed;
        run_m2_t4_sheet4_q1_dep12;
        run_m2_t5_branches_and_flush;
        run_m2_t6_bubble_sort_lec;
        run_m2_t7_array64_plain;
        run_m2_t8_array64_unroll2;
        run_m2_t9_array64_unroll4;
    end
endtask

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
