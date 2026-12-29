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

    `include "m1_generated_tests.vh"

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
