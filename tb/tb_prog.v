// ============================================================================
// tb_prog.v -- Program-driven testbench shared by every ECE447-RISC32 core
// ----------------------------------------------------------------------------
// Loads any program, runs it on the selected core, and dumps the final
// architectural state plus performance counters. scripts compare the dump
// with the golden ISS (M1 asm_and_sim.py), so this testbench is self-checking
// at the regression level (regress.py fails on any mismatch).
//
//   CORE = 0 : M1 scalar_cpu (frozen baseline)
//   CORE = 1 : M2 superscalar_cpu_m2, POLICY = 0 (Policy A)
//   CORE = 2 : M2 superscalar_cpu_m2, POLICY = 1 (Policy B)
//   CORE = 3 : M3 superscalar_cpu_m3 (Policy C)
//   CORE = 4 : superscalar_top, the single policy-selectable top level, with
//              POLICY = TOP_POLICY (0 = A, 1 = B, 2 = C). Same checks as above;
//              proves the wrapper selects the right machine.
//   UNIT_LAT = 1 : every unit has latency 1 (Sheet 4 comparison mode, M2/M3)
//
// Plusargs: +imem=<hex> +dmem=<hex> (optional) +dump=<file> +max=<cycles>
//           +trace=<file> (cycle-by-cycle issue trace, M2/M3) +vcd=<file>
//           +regs=<hex>  (optional) 32 words: R0..R15 then F0..F15, written into
//                        the register file right after reset (Sheet 4 timing runs)
// ============================================================================
`timescale 1ns/1ps

module tb_prog;
    parameter CORE     = 1;
    parameter UNIT_LAT = 0;
    parameter NUM_ALU  = 2;     // M3 only
    parameter ROB_SIZE = 16;    // M3 only
    parameter WINDOW   = 8;     // M3 only (integer reservation-station entries)
    parameter BTFN     = 1;     // M3 only: 1 backward-taken prediction, 0 always not-taken
    parameter TOP_POLICY = 2;   // CORE = 4 only

    reg clk = 1'b0, rst = 1'b1;
    always #5 clk = ~clk;

    wire        halted;
    wire [31:0] cyc, ret;
    integer     fd, tfd, i, max_cycles, n;
    reg [4095:0] fname;
    reg [31:0]  preg [0:31];
    reg         have_regs, have_d;
    reg [4095:0] dname;

    generate
        if (CORE == 0) begin : g_core
            wire [31:0] pc, sd, sb, ss, br, mp;
            scalar_cpu dut (
                .clk(clk), .rst(rst), .halted(halted), .pc_out(pc),
                .cycle_count(cyc), .instr_committed(ret),
                .stall_data_hazard(sd), .stall_branch_flush(sb), .stall_structural(ss),
                .branch_count(br), .branch_mispredict_count(mp));
            task mem_clear;
                for (i = 0; i < 1024; i = i + 1) begin dut.u_imem.mem[i] = 32'h0; dut.u_dmem.mem[i] = 32'h0; end
            endtask
            task mem_load(input reg [4095:0] fi, input reg [4095:0] fd_, input reg have_d);
                begin
                    $readmemh(fi, dut.u_imem.mem);
                    if (have_d) $readmemh(fd_, dut.u_dmem.mem);
                end
            endtask
            function [31:0] dword(input integer a); dword = dut.u_dmem.mem[a]; endfunction
            task dump_state(input integer f);
                begin
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "R %0d %h", i, dut.u_irf.regs[i]);
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "F %0d %h", i, dut.u_frf.regs[i]);
                end
            endtask
            task dump_perf(input integer f);
                begin
                    $fdisplay(f, "P stall_data %0d\nP stall_branch %0d\nP stall_struct %0d", sd, sb, ss);
                    $fdisplay(f, "P branches %0d\nP mispredicts %0d", br, mp);
                end
            endtask
            task trace_cycle(input integer f); begin end endtask
            task preload;
                begin
                    for (i = 1; i < 16; i = i + 1) dut.u_irf.regs[i] = preg[i];
                    for (i = 0; i < 16; i = i + 1) dut.u_frf.regs[i] = preg[16 + i];
                end
            endtask
        end else if (CORE == 1 || CORE == 2) begin : g_core
            wire [31:0] pc, dual, sgl, sd, ss, sb, si, br, mp, war, waw, a0, a1, fp, lsu;
            wire d_i0, d_i1, d_fpv, d_lsuv, d_sd, d_ss, d_si, d_br;
            wire [31:0] d_pc0, d_pc1, d_fppc, d_lsupc;
            wire [1:0] d_fu0, d_fu1;
            superscalar_cpu_m2 #(.POLICY(CORE - 1), .UNIT_LATENCY_MODE(UNIT_LAT)) dut (
                .clk(clk), .rst(rst), .halted(halted), .pc_out(pc),
                .cycle_count(cyc), .instr_committed(ret),
                .dual_issue_cycles(dual), .single_issue_cycles(sgl),
                .stall_data_hazard(sd), .stall_structural(ss),
                .stall_branch_flush(sb), .stall_inorder_comp(si),
                .branch_count(br), .branch_mispredict_count(mp),
                .war_detected_count(war), .waw_stall_count(waw),
                .alu0_busy_cycles(a0), .alu1_busy_cycles(a1),
                .fpu_busy_cycles(fp), .lsu_busy_cycles(lsu),
                .dbg_issue0(d_i0), .dbg_issue1(d_i1), .dbg_pc0(d_pc0), .dbg_pc1(d_pc1),
                .dbg_fu0(d_fu0), .dbg_fu1(d_fu1),
                .dbg_fp_wb_valid(d_fpv), .dbg_fp_wb_pc(d_fppc),
                .dbg_lsu_wb_valid(d_lsuv), .dbg_lsu_wb_pc(d_lsupc),
                .dbg_stall_data(d_sd), .dbg_stall_struct(d_ss),
                .dbg_stall_inorder(d_si), .dbg_branch_taken(d_br));
            task mem_clear;
                for (i = 0; i < 1024; i = i + 1) begin dut.u_imem.mem[i] = 32'h0; dut.u_dmem.mem[i] = 32'h0; end
            endtask
            task mem_load(input reg [4095:0] fi, input reg [4095:0] fd_, input reg have_d);
                begin
                    $readmemh(fi, dut.u_imem.mem);
                    if (have_d) $readmemh(fd_, dut.u_dmem.mem);
                end
            endtask
            function [31:0] dword(input integer a); dword = dut.u_dmem.mem[a]; endfunction
            task dump_state(input integer f);
                begin
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "R %0d %h", i, dut.u_irf.regs[i]);
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "F %0d %h", i, dut.u_frf.regs[i]);
                end
            endtask
            task dump_perf(input integer f);
                begin
                    $fdisplay(f, "P dual_issue %0d\nP single_issue %0d", dual, sgl);
                    $fdisplay(f, "P stall_data %0d\nP stall_struct %0d\nP stall_branch %0d\nP stall_inorder %0d",
                              sd, ss, sb, si);
                    $fdisplay(f, "P branches %0d\nP mispredicts %0d\nP war %0d\nP waw_stall %0d", br, mp, war, waw);
                    $fdisplay(f, "P alu0 %0d\nP alu1 %0d\nP fpu %0d\nP lsu %0d", a0, a1, fp, lsu);
                end
            endtask
            task preload;
                begin
                    for (i = 1; i < 16; i = i + 1) dut.u_irf.regs[i] = preg[i];
                    for (i = 0; i < 16; i = i + 1) dut.u_frf.regs[i] = preg[16 + i];
                end
            endtask
            // one line per cycle: issue slot 0 / slot 1 (pc word index, FU) and write-backs
            task trace_cycle(input integer f);
                begin
                    $fdisplay(f, "%0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                              cyc, d_i0, d_pc0 >> 2, d_fu0, d_i1, d_pc1 >> 2, d_fu1,
                              d_fpv, d_fppc >> 2, d_lsuv, d_lsupc >> 2, d_sd, d_ss, d_si, d_br);
                end
            endtask
        end else if (CORE == 4 && TOP_POLICY < 2) begin : g_core
            superscalar_top #(.POLICY(TOP_POLICY), .UNIT_LATENCY_MODE(UNIT_LAT)) dut (
                .clk(clk), .rst(rst), .halted(halted),
                .cycle_count(cyc), .instr_committed(ret));
            task mem_clear;
                for (i = 0; i < 1024; i = i + 1) begin dut.g_pol.cpu.u_imem.mem[i] = 32'h0; dut.g_pol.cpu.u_dmem.mem[i] = 32'h0; end
            endtask
            task mem_load(input reg [4095:0] fi, input reg [4095:0] fd_, input reg have_d);
                begin
                    $readmemh(fi, dut.g_pol.cpu.u_imem.mem);
                    if (have_d) $readmemh(fd_, dut.g_pol.cpu.u_dmem.mem);
                end
            endtask
            function [31:0] dword(input integer a); dword = dut.g_pol.cpu.u_dmem.mem[a]; endfunction
            task dump_state(input integer f);
                begin
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "R %0d %h", i, dut.g_pol.cpu.u_irf.regs[i]);
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "F %0d %h", i, dut.g_pol.cpu.u_frf.regs[i]);
                end
            endtask
            task dump_perf(input integer f);
                begin
                    $fdisplay(f, "P stall_data %0d\nP stall_struct %0d\nP stall_branch %0d\nP stall_inorder %0d",
                              dut.g_pol.cpu.stall_data_hazard, dut.g_pol.cpu.stall_structural,
                              dut.g_pol.cpu.stall_branch_flush, dut.g_pol.cpu.stall_inorder_comp);
                end
            endtask
            task trace_cycle(input integer f); begin end endtask
            task preload;
                begin
                    for (i = 1; i < 16; i = i + 1) dut.g_pol.cpu.u_irf.regs[i] = preg[i];
                    for (i = 0; i < 16; i = i + 1) dut.g_pol.cpu.u_frf.regs[i] = preg[16 + i];
                end
            endtask
        end else if (CORE == 4) begin : g_core
            superscalar_top #(.POLICY(2), .UNIT_LATENCY_MODE(UNIT_LAT), .NUM_INT_ALUS(NUM_ALU),
                              .ROB_SIZE(ROB_SIZE), .WINDOW_SIZE(WINDOW), .BTFN(BTFN)) dut (
                .clk(clk), .rst(rst), .halted(halted),
                .cycle_count(cyc), .instr_committed(ret));
            task mem_clear;
                for (i = 0; i < 1024; i = i + 1) begin dut.g_pol.cpu.u_imem.mem[i] = 32'h0; dut.g_pol.cpu.u_dmem.mem[i] = 32'h0; end
            endtask
            task mem_load(input reg [4095:0] fi, input reg [4095:0] fd_, input reg have_d);
                begin
                    $readmemh(fi, dut.g_pol.cpu.u_imem.mem);
                    if (have_d) $readmemh(fd_, dut.g_pol.cpu.u_dmem.mem);
                end
            endtask
            function [31:0] dword(input integer a); dword = dut.g_pol.cpu.u_dmem.mem[a]; endfunction
            task dump_state(input integer f);
                begin
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "R %0d %h", i, dut.g_pol.cpu.arch_value(i));
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "F %0d %h", i, dut.g_pol.cpu.arch_value(16 + i));
                end
            endtask
            task dump_perf(input integer f); begin dut.g_pol.cpu.dump_perf(f); end endtask
            task trace_cycle(input integer f); begin end endtask
            task preload;
                begin
                    for (i = 1; i < 32; i = i + 1) dut.g_pol.cpu.prf[i] = preg[i];
                end
            endtask
        end else begin : g_core
            superscalar_cpu_m3 #(.UNIT_LATENCY_MODE(UNIT_LAT), .NUM_INT_ALUS(NUM_ALU),
                                 .ROB_SIZE(ROB_SIZE), .WINDOW_SIZE(WINDOW), .BTFN(BTFN)) dut (
                .clk(clk), .rst(rst), .halted(halted),
                .cycle_count(cyc), .instr_committed(ret));
            task mem_clear;
                for (i = 0; i < 1024; i = i + 1) begin dut.u_imem.mem[i] = 32'h0; dut.u_dmem.mem[i] = 32'h0; end
            endtask
            task mem_load(input reg [4095:0] fi, input reg [4095:0] fd_, input reg have_d);
                begin
                    $readmemh(fi, dut.u_imem.mem);
                    if (have_d) $readmemh(fd_, dut.u_dmem.mem);
                end
            endtask
            function [31:0] dword(input integer a); dword = dut.u_dmem.mem[a]; endfunction
            task dump_state(input integer f);
                begin
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "R %0d %h", i, dut.arch_value(i));
                    for (i = 0; i < 16; i = i + 1) $fdisplay(f, "F %0d %h", i, dut.arch_value(16 + i));
                end
            endtask
            task dump_perf(input integer f); begin dut.dump_perf(f); end endtask
            task trace_cycle(input integer f); begin dut.trace_cycle(f); end endtask
            // at reset the rename tables map architectural ID a -> physical register a
            task preload;
                begin
                    for (i = 1; i < 32; i = i + 1) dut.prf[i] = preg[i];
                end
            endtask
        end
    endgenerate

    initial begin
        if (!$value$plusargs("max=%d", max_cycles)) max_cycles = 100000;
        g_core.mem_clear;
        if (!$value$plusargs("imem=%s", fname)) begin $display("ERROR: +imem=<file> is required"); $finish; end
        have_d = $value$plusargs("dmem=%s", dname);
        g_core.mem_load(fname, dname, have_d);
        have_regs = $value$plusargs("regs=%s", fname);
        if (have_regs) $readmemh(fname, preg);
        if ($value$plusargs("vcd=%s", fname)) begin $dumpfile(fname); $dumpvars(0, tb_prog); end
        tfd = 0;
        if ($value$plusargs("trace=%s", fname)) tfd = $fopen(fname, "w");

        rst = 1'b1;
        repeat (2) @(posedge clk);
        #1 rst = 1'b0;
        if (have_regs) g_core.preload;   // registers were cleared by reset; set them before the first read
        n = 0;
        while (!halted && n < max_cycles) begin
            if (tfd) g_core.trace_cycle(tfd);
            @(posedge clk); #1; n = n + 1;
        end

        if (!halted) $display("TIMEOUT core=%0d after %0d cycles", CORE, n);
        else $display("HALT core=%0d unit=%0d cycles=%0d retired=%0d", CORE, UNIT_LAT, cyc, ret);
        if ($value$plusargs("dump=%s", fname)) begin
            fd = $fopen(fname, "w");
            $fdisplay(fd, "HALTED %0d\nCYCLES %0d\nRETIRED %0d", halted, cyc, ret);
            g_core.dump_state(fd);
            for (i = 0; i < 1024; i = i + 1)
                if (g_core.dword(i) !== 32'h0) $fdisplay(fd, "M %0d %h", i, g_core.dword(i));
            g_core.dump_perf(fd);
            $fclose(fd);
        end
        if (tfd) $fclose(tfd);
        $finish;
    end
endmodule
