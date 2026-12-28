// ============================================================================
// EDA PLAYGROUND TESTBENCH BUNDLE -- Milestone 1 Self-Checking TB
// Paste into testbench.sv (set Tools & Simulators -> Icarus Verilog 12.0)
// Note: EPWave requires dump.vcd or scalar_m1.vcd (configured below).
// ============================================================================
// ============================================================================
// tb_scalar_cpu.v -- Self-Checking Milestone 1 Scalar Baseline Testbench
// Standard: Verilog-2001 (iverilog -g2005 & EDA Playground compatible)
// Generates VCD waveform: scalar_m1.vcd
// ============================================================================
`timescale 1ns/1ps

module tb_scalar_cpu;
    reg         clk;
    reg         rst;
    wire        halted;
    wire [31:0] pc_out;
    wire [31:0] cycle_count;
    wire [31:0] instr_committed;
    wire [31:0] stall_data_hazard;
    wire [31:0] stall_branch_flush;
    wire [31:0] stall_structural;
    wire [31:0] branch_count;
    wire [31:0] branch_mispredict_count;

    scalar_cpu #(
        .IMEM_WORDS(1024),
        .DMEM_WORDS(1024),
        .IMEM_FILE (""),
        .DMEM_FILE ("")
    ) dut (
        .clk                    (clk),
        .rst                    (rst),
        .halted                 (halted),
        .pc_out                 (pc_out),
        .cycle_count            (cycle_count),
        .instr_committed        (instr_committed),
        .stall_data_hazard      (stall_data_hazard),
        .stall_branch_flush     (stall_branch_flush),
        .stall_structural       (stall_structural),
        .branch_count           (branch_count),
        .branch_mispredict_count(branch_mispredict_count)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer total_tests;
    integer passed_tests;
    integer failed_tests;
    integer test_errs;
    integer i;
    real    cpi_val;
    real    ipc_val;

    task clear_memories;
        begin
            for (i = 0; i < 1024; i = i + 1) begin
                dut.u_imem.mem[i] = 32'h0000_0000;
                dut.u_dmem.mem[i] = 32'h0000_0000;
            end
        end
    endtask

    task run_until_halt;
        input integer max_cycles;
        integer cyc;
        begin
            rst = 1'b1;
            @(posedge clk);
            @(posedge clk);
            #1;
            rst = 1'b0;
            cyc = 0;
            while (!halted && (cyc < max_cycles)) begin
                @(posedge clk);
                #1;
                cyc = cyc + 1;
            end
            if (!halted) begin
                $display("  [FAIL] TIMEOUT after %0d cycles (PC=0x%08X)", max_cycles, pc_out);
                test_errs = test_errs + 1;
            end
        end
    endtask

    task check_irf;
        input integer idx;
        input [31:0] expected;
        reg   [31:0] actual;
        begin
            actual = dut.u_irf.regs[idx];
            if (actual !== expected) begin
                $display("  [FAIL] R%0d mismatch: got 0x%08X, expected 0x%08X", idx, actual, expected);
                test_errs = test_errs + 1;
            end
        end
    endtask

    task check_frf;
        input integer idx;
        input [31:0] expected;
        reg   [31:0] actual;
        begin
            actual = dut.u_frf.regs[idx];
            if (actual !== expected) begin
                $display("  [FAIL] F%0d mismatch: got 0x%08X, expected 0x%08X", idx, actual, expected);
                test_errs = test_errs + 1;
            end
        end
    endtask

    task check_dmem;
        input integer widx;
        input [31:0] expected;
        reg   [31:0] actual;
        begin
            actual = dut.u_dmem.mem[widx];
            if (actual !== expected) begin
                $display("  [FAIL] DMEM[%0d] mismatch: got 0x%08X, expected 0x%08X", widx, actual, expected);
                test_errs = test_errs + 1;
            end
        end
    endtask

    task check_retired;
        input [511:0] tname;
        input [31:0]  expected;
        begin
            if (instr_committed !== expected) begin
                $display("  [FAIL] %0s retired count mismatch: got %0d, expected %0d",
                         tname, instr_committed, expected);
                test_errs = test_errs + 1;
            end
        end
    endtask

    task check_gt_zero;
        input [511:0] label;
        input [31:0]  val;
        begin
            if (val == 32'd0) begin
                $display("  [FAIL] Expected %0s > 0, got 0", label);
                test_errs = test_errs + 1;
            end
        end
    endtask

    task report_test;
        input [511:0] tname;
        begin
            total_tests = total_tests + 1;
            if (instr_committed > 0) begin
                cpi_val = cycle_count * 1.0 / instr_committed;
                ipc_val = instr_committed * 1.0 / cycle_count;
            end else begin
                cpi_val = 0.0;
                ipc_val = 0.0;
            end
            $display("  Metrics: cycles=%0d retired=%0d CPI=%.3f IPC=%.3f data_stalls=%0d br_flushes=%0d struct_stalls=%0d br=%0d mispred=%0d",
                     cycle_count, instr_committed, cpi_val, ipc_val,
                     stall_data_hazard, stall_branch_flush, stall_structural,
                     branch_count, branch_mispredict_count);
            if (test_errs == 0) begin
                $display("  [PASS] %0s", tname);
                passed_tests = passed_tests + 1;
            end else begin
                $display("  [FAIL] %0s (%0d errors)", tname, test_errs);
                failed_tests = failed_tests + 1;
            end
        end
    endtask
// Auto-generated by outputs/scripts/asm_and_sim.py -- DO NOT EDIT MANUALLY
// Contains assembled programs, initial DMEM, and bit-exact golden expectations.

task run_test1_alu_basic;
    begin
        $display("\n=== [1/7] test1_alu_basic: All integer ALU, shift, MUL/MULI, SLT, and R0 immutability ===");
        clear_memories;
        dut.u_imem.mem[0] = 32'h0840000C;
        dut.u_imem.mem[1] = 32'h0883FFFC;
        dut.u_imem.mem[2] = 32'h04C48000;
        dut.u_imem.mem[3] = 32'h05048100;
        dut.u_imem.mem[4] = 32'h05448200;
        dut.u_imem.mem[5] = 32'h05848300;
        dut.u_imem.mem[6] = 32'h05C48400;
        dut.u_imem.mem[7] = 32'h0A000002;
        dut.u_imem.mem[8] = 32'h06460500;
        dut.u_imem.mem[9] = 32'h068A0600;
        dut.u_imem.mem[10] = 32'h06CA0700;
        dut.u_imem.mem[11] = 32'h07040803;
        dut.u_imem.mem[12] = 32'h07480904;
        dut.u_imem.mem[13] = 32'h07880A01;
        dut.u_imem.mem[14] = 32'h07C84B00;
        dut.u_imem.mem[15] = 32'h04C51000;
        dut.u_imem.mem[16] = 32'h0D07FFFD;
        dut.u_imem.mem[17] = 32'h080003E7;
        dut.u_imem.mem[18] = 32'hFC000000;
        run_until_halt(2000);
        test_errs = 0;
        check_retired("test1_alu_basic", 18);
        check_irf(0, 32'h00000000);
        check_irf(1, 32'h0000000C);
        check_irf(2, 32'hFFFFFFFC);
        check_irf(3, 32'h000000C0);
        check_irf(4, 32'hFFFFFFDC);
        check_irf(5, 32'h0000000C);
        check_irf(6, 32'hFFFFFFFC);
        check_irf(7, 32'hFFFFFFF0);
        check_irf(8, 32'h00000002);
        check_irf(9, 32'h00000030);
        check_irf(10, 32'h3FFFFFFF);
        check_irf(11, 32'hFFFFFFFF);
        check_irf(12, 32'h00000060);
        check_irf(13, 32'h0FFFFFFF);
        check_irf(14, 32'hFFFFFFFE);
        check_irf(15, 32'h00000001);
        report_test("test1_alu_basic");
    end
endtask

task run_test2_forwarding_chains;
    begin
        $display("\n=== [2/7] test2_forwarding_chains: EX->EX, MEM->EX, WB->ID forwarding and back-to-back SW forwarding ===");
        clear_memories;
        dut.u_imem.mem[0] = 32'h0840000A;
        dut.u_imem.mem[1] = 32'h04844000;
        dut.u_imem.mem[2] = 32'h04C84000;
        dut.u_imem.mem[3] = 32'h050C8000;
        dut.u_imem.mem[4] = 32'h05504100;
        dut.u_imem.mem[5] = 32'h09800040;
        dut.u_imem.mem[6] = 32'h24194000;
        dut.u_imem.mem[7] = 32'h05D50000;
        dut.u_imem.mem[8] = 32'h2419C004;
        dut.u_imem.mem[9] = 32'hFC000000;
        run_until_halt(2000);
        test_errs = 0;
        check_retired("test2_forwarding_chains", 9);
        check_irf(0, 32'h00000000);
        check_irf(1, 32'h0000000A);
        check_irf(2, 32'h00000014);
        check_irf(3, 32'h0000001E);
        check_irf(4, 32'h00000032);
        check_irf(5, 32'h00000028);
        check_irf(6, 32'h00000040);
        check_irf(7, 32'h0000005A);
        check_irf(8, 32'h00000000);
        check_irf(9, 32'h00000000);
        check_irf(10, 32'h00000000);
        check_irf(11, 32'h00000000);
        check_irf(12, 32'h00000000);
        check_irf(13, 32'h00000000);
        check_irf(14, 32'h00000000);
        check_irf(15, 32'h00000000);
        check_dmem(16, 32'h00000028);
        check_dmem(17, 32'h0000005A);
        report_test("test2_forwarding_chains");
    end
endtask

task run_test3_load_use_hazard;
    begin
        $display("\n=== [3/7] test3_load_use_hazard: Mandatory load-use stall followed by dependent ALU & store ===");
        clear_memories;
        dut.u_imem.mem[0] = 32'h08400000;
        dut.u_imem.mem[1] = 32'h20840000;
        dut.u_imem.mem[2] = 32'h04C88000;
        dut.u_imem.mem[3] = 32'h21040004;
        dut.u_imem.mem[4] = 32'h09500011;
        dut.u_imem.mem[5] = 32'h058D4000;
        dut.u_imem.mem[6] = 32'h2405800C;
        dut.u_imem.mem[7] = 32'h21C40008;
        dut.u_imem.mem[8] = 32'h2405C010;
        dut.u_imem.mem[9] = 32'hFC000000;
        dut.u_dmem.mem[0] = 32'h00000064;
        dut.u_dmem.mem[1] = 32'h00000017;
        dut.u_dmem.mem[2] = 32'h00000007;
        run_until_halt(2000);
        test_errs = 0;
        check_retired("test3_load_use_hazard", 9);
        check_irf(0, 32'h00000000);
        check_irf(1, 32'h00000000);
        check_irf(2, 32'h00000064);
        check_irf(3, 32'h000000C8);
        check_irf(4, 32'h00000017);
        check_irf(5, 32'h00000028);
        check_irf(6, 32'h000000F0);
        check_irf(7, 32'h00000007);
        check_irf(8, 32'h00000000);
        check_irf(9, 32'h00000000);
        check_irf(10, 32'h00000000);
        check_irf(11, 32'h00000000);
        check_irf(12, 32'h00000000);
        check_irf(13, 32'h00000000);
        check_irf(14, 32'h00000000);
        check_irf(15, 32'h00000000);
        check_dmem(0, 32'h00000064);
        check_dmem(1, 32'h00000017);
        check_dmem(2, 32'h00000007);
        check_dmem(3, 32'h000000F0);
        check_dmem(4, 32'h00000007);
        check_gt_zero("test3_load_use_hazard: stall_data_hazard", stall_data_hazard);
        report_test("test3_load_use_hazard");
    end
endtask

task run_test4_fp_unit;
    begin
        $display("\n=== [4/7] test4_fp_unit: FLW, FADD, FSUB, FMUL, FP forwarding, FP load-use, F0 writable, FSW ===");
        clear_memories;
        dut.u_imem.mem[0] = 32'h08400000;
        dut.u_imem.mem[1] = 32'h28040000;
        dut.u_imem.mem[2] = 32'h28440004;
        dut.u_imem.mem[3] = 32'h10804000;
        dut.u_imem.mem[4] = 32'h28C40008;
        dut.u_imem.mem[5] = 32'h1108C100;
        dut.u_imem.mem[6] = 32'h2944000C;
        dut.u_imem.mem[7] = 32'h11914200;
        dut.u_imem.mem[8] = 32'h11D80000;
        dut.u_imem.mem[9] = 32'h2C058010;
        dut.u_imem.mem[10] = 32'h2C05C014;
        dut.u_imem.mem[11] = 32'hFC000000;
        dut.u_dmem.mem[0] = 32'h3FC00000;
        dut.u_dmem.mem[1] = 32'h40100000;
        dut.u_dmem.mem[2] = 32'h3FA00000;
        dut.u_dmem.mem[3] = 32'h40400000;
        run_until_halt(2000);
        test_errs = 0;
        check_retired("test4_fp_unit", 11);
        check_irf(0, 32'h00000000);
        check_irf(1, 32'h00000000);
        check_irf(2, 32'h00000000);
        check_irf(3, 32'h00000000);
        check_irf(4, 32'h00000000);
        check_irf(5, 32'h00000000);
        check_irf(6, 32'h00000000);
        check_irf(7, 32'h00000000);
        check_irf(8, 32'h00000000);
        check_irf(9, 32'h00000000);
        check_irf(10, 32'h00000000);
        check_irf(11, 32'h00000000);
        check_irf(12, 32'h00000000);
        check_irf(13, 32'h00000000);
        check_irf(14, 32'h00000000);
        check_irf(15, 32'h00000000);
        check_frf(0, 32'h3FC00000);
        check_frf(1, 32'h40100000);
        check_frf(2, 32'h40700000);
        check_frf(3, 32'h3FA00000);
        check_frf(4, 32'h40200000);
        check_frf(5, 32'h40400000);
        check_frf(6, 32'h40F00000);
        check_frf(7, 32'h41100000);
        check_frf(8, 32'h00000000);
        check_frf(9, 32'h00000000);
        check_frf(10, 32'h00000000);
        check_frf(11, 32'h00000000);
        check_frf(12, 32'h00000000);
        check_frf(13, 32'h00000000);
        check_frf(14, 32'h00000000);
        check_frf(15, 32'h00000000);
        check_dmem(0, 32'h3FC00000);
        check_dmem(1, 32'h40100000);
        check_dmem(2, 32'h3FA00000);
        check_dmem(3, 32'h40400000);
        check_dmem(4, 32'h40F00000);
        check_dmem(5, 32'h41100000);
        check_gt_zero("test4_fp_unit: stall_data_hazard", stall_data_hazard);
        report_test("test4_fp_unit");
    end
endtask

task run_test5_branches_and_flush;
    begin
        $display("\n=== [5/7] test5_branches_and_flush: BEQ/BNE/BGEZ/BLT taken & not-taken, JMP, shadow-slot poison & HALT flush ===");
        clear_memories;
        dut.u_imem.mem[0] = 32'h08400005;
        dut.u_imem.mem[1] = 32'h08800005;
        dut.u_imem.mem[2] = 32'h08C3FFFE;
        dut.u_imem.mem[3] = 32'h40048002;
        dut.u_imem.mem[4] = 32'hFC000000;
        dut.u_imem.mem[5] = 32'h0A8003E7;
        dut.u_imem.mem[6] = 32'h09000001;
        dut.u_imem.mem[7] = 32'h4004C00F;
        dut.u_imem.mem[8] = 32'h09400002;
        dut.u_imem.mem[9] = 32'h4404C002;
        dut.u_imem.mem[10] = 32'h0AC00378;
        dut.u_imem.mem[11] = 32'h0B000309;
        dut.u_imem.mem[12] = 32'h480C000A;
        dut.u_imem.mem[13] = 32'h48040002;
        dut.u_imem.mem[14] = 32'h0B40029A;
        dut.u_imem.mem[15] = 32'h00000000;
        dut.u_imem.mem[16] = 32'h4C0C4002;
        dut.u_imem.mem[17] = 32'h0B80022B;
        dut.u_imem.mem[18] = 32'h00000000;
        dut.u_imem.mem[19] = 32'h4C04C003;
        dut.u_imem.mem[20] = 32'h60000003;
        dut.u_imem.mem[21] = 32'h0BC001BC;
        dut.u_imem.mem[22] = 32'h00000000;
        dut.u_imem.mem[23] = 32'h0A4004D2;
        dut.u_imem.mem[24] = 32'h0980002A;
        dut.u_imem.mem[25] = 32'hFC000000;
        run_until_halt(2000);
        test_errs = 0;
        check_retired("test5_branches_and_flush", 14);
        check_irf(0, 32'h00000000);
        check_irf(1, 32'h00000005);
        check_irf(2, 32'h00000005);
        check_irf(3, 32'hFFFFFFFE);
        check_irf(4, 32'h00000001);
        check_irf(5, 32'h00000002);
        check_irf(6, 32'h0000002A);
        check_irf(7, 32'h00000000);
        check_irf(8, 32'h00000000);
        check_irf(9, 32'h00000000);
        check_irf(10, 32'h00000000);
        check_irf(11, 32'h00000000);
        check_irf(12, 32'h00000000);
        check_irf(13, 32'h00000000);
        check_irf(14, 32'h00000000);
        check_irf(15, 32'h00000000);
        check_gt_zero("test5_branches_and_flush: stall_branch_flush", stall_branch_flush);
        report_test("test5_branches_and_flush");
    end
endtask

task run_test6_array_add_16;
    begin
        $display("\n=== [6/7] test6_array_add_16: Array loop x[i] = x[i] + s over 16 elements (M4 64-element foundation) ===");
        clear_memories;
        dut.u_imem.mem[0] = 32'h08400000;
        dut.u_imem.mem[1] = 32'h08800040;
        dut.u_imem.mem[2] = 32'h08C00007;
        dut.u_imem.mem[3] = 32'h21040000;
        dut.u_imem.mem[4] = 32'h0510C000;
        dut.u_imem.mem[5] = 32'h24050000;
        dut.u_imem.mem[6] = 32'h08440004;
        dut.u_imem.mem[7] = 32'h4C04BFFB;
        dut.u_imem.mem[8] = 32'hFC000000;
        dut.u_dmem.mem[0] = 32'h0000000A;
        dut.u_dmem.mem[1] = 32'h00000014;
        dut.u_dmem.mem[2] = 32'h0000001E;
        dut.u_dmem.mem[3] = 32'h00000028;
        dut.u_dmem.mem[4] = 32'h00000032;
        dut.u_dmem.mem[5] = 32'h0000003C;
        dut.u_dmem.mem[6] = 32'h00000046;
        dut.u_dmem.mem[7] = 32'h00000050;
        dut.u_dmem.mem[8] = 32'h0000005A;
        dut.u_dmem.mem[9] = 32'h00000064;
        dut.u_dmem.mem[10] = 32'h0000006E;
        dut.u_dmem.mem[11] = 32'h00000078;
        dut.u_dmem.mem[12] = 32'h00000082;
        dut.u_dmem.mem[13] = 32'h0000008C;
        dut.u_dmem.mem[14] = 32'h00000096;
        dut.u_dmem.mem[15] = 32'h000000A0;
        run_until_halt(2000);
        test_errs = 0;
        check_retired("test6_array_add_16", 83);
        check_irf(0, 32'h00000000);
        check_irf(1, 32'h00000040);
        check_irf(2, 32'h00000040);
        check_irf(3, 32'h00000007);
        check_irf(4, 32'h000000A7);
        check_irf(5, 32'h00000000);
        check_irf(6, 32'h00000000);
        check_irf(7, 32'h00000000);
        check_irf(8, 32'h00000000);
        check_irf(9, 32'h00000000);
        check_irf(10, 32'h00000000);
        check_irf(11, 32'h00000000);
        check_irf(12, 32'h00000000);
        check_irf(13, 32'h00000000);
        check_irf(14, 32'h00000000);
        check_irf(15, 32'h00000000);
        check_dmem(0, 32'h00000011);
        check_dmem(1, 32'h0000001B);
        check_dmem(2, 32'h00000025);
        check_dmem(3, 32'h0000002F);
        check_dmem(4, 32'h00000039);
        check_dmem(5, 32'h00000043);
        check_dmem(6, 32'h0000004D);
        check_dmem(7, 32'h00000057);
        check_dmem(8, 32'h00000061);
        check_dmem(9, 32'h0000006B);
        check_dmem(10, 32'h00000075);
        check_dmem(11, 32'h0000007F);
        check_dmem(12, 32'h00000089);
        check_dmem(13, 32'h00000093);
        check_dmem(14, 32'h0000009D);
        check_dmem(15, 32'h000000A7);
        check_gt_zero("test6_array_add_16: stall_data_hazard", stall_data_hazard);
        check_gt_zero("test6_array_add_16: stall_branch_flush", stall_branch_flush);
        report_test("test6_array_add_16");
    end
endtask

task run_test7_bubble_sort_inner;
    begin
        $display("\n=== [7/7] test7_bubble_sort_inner: Bubble-sort compare-and-swap over 6-element unsorted array ===");
        clear_memories;
        dut.u_imem.mem[0] = 32'h0A800005;
        dut.u_imem.mem[1] = 32'h08400000;
        dut.u_imem.mem[2] = 32'h08800014;
        dut.u_imem.mem[3] = 32'h20C40000;
        dut.u_imem.mem[4] = 32'h21040004;
        dut.u_imem.mem[5] = 32'h4C0D0003;
        dut.u_imem.mem[6] = 32'h400D0002;
        dut.u_imem.mem[7] = 32'h24050000;
        dut.u_imem.mem[8] = 32'h2404C004;
        dut.u_imem.mem[9] = 32'h08440004;
        dut.u_imem.mem[10] = 32'h4C04BFF8;
        dut.u_imem.mem[11] = 32'h0AABFFFF;
        dut.u_imem.mem[12] = 32'h44283FF4;
        dut.u_imem.mem[13] = 32'hFC000000;
        dut.u_dmem.mem[0] = 32'h0000002A;
        dut.u_dmem.mem[1] = 32'h00000007;
        dut.u_dmem.mem[2] = 32'h00000013;
        dut.u_dmem.mem[3] = 32'h00000003;
        dut.u_dmem.mem[4] = 32'h00000058;
        dut.u_dmem.mem[5] = 32'h0000000C;
        run_until_halt(2000);
        test_errs = 0;
        check_retired("test7_bubble_sort_inner", 170);
        check_irf(0, 32'h00000000);
        check_irf(1, 32'h00000014);
        check_irf(2, 32'h00000014);
        check_irf(3, 32'h0000002A);
        check_irf(4, 32'h00000058);
        check_irf(5, 32'h00000000);
        check_irf(6, 32'h00000000);
        check_irf(7, 32'h00000000);
        check_irf(8, 32'h00000000);
        check_irf(9, 32'h00000000);
        check_irf(10, 32'h00000000);
        check_irf(11, 32'h00000000);
        check_irf(12, 32'h00000000);
        check_irf(13, 32'h00000000);
        check_irf(14, 32'h00000000);
        check_irf(15, 32'h00000000);
        check_dmem(0, 32'h00000003);
        check_dmem(1, 32'h00000007);
        check_dmem(2, 32'h0000000C);
        check_dmem(3, 32'h00000013);
        check_dmem(4, 32'h0000002A);
        check_dmem(5, 32'h00000058);
        check_gt_zero("test7_bubble_sort_inner: stall_data_hazard", stall_data_hazard);
        check_gt_zero("test7_bubble_sort_inner: stall_branch_flush", stall_branch_flush);
        report_test("test7_bubble_sort_inner");
    end
endtask

task run_all_tests;
    begin
        run_test1_alu_basic;
        run_test2_forwarding_chains;
        run_test3_load_use_hazard;
        run_test4_fp_unit;
        run_test5_branches_and_flush;
        run_test6_array_add_16;
        run_test7_bubble_sort_inner;
    end
endtask

    initial begin
        $dumpfile("scalar_m1.vcd");
        $dumpvars(0, tb_scalar_cpu);

        rst          = 1'b1;
        total_tests  = 0;
        passed_tests = 0;
        failed_tests = 0;
        test_errs    = 0;

        run_all_tests;

        $display("\n============================================================");
        $display("M1 SCALAR BASELINE SUMMARY: %0d/%0d PASSED, %0d FAILED",
                 passed_tests, total_tests, failed_tests);
        $display("============================================================");
        if (failed_tests != 0) begin
            $fatal(1, "M1 verification failed.");
        end
        $finish;
    end
endmodule
