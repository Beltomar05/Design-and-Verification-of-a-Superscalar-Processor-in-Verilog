// ============================================================================
// regfile_fp_dual.v -- 16x32-bit FP RF (F0 IS writable), 4 Async Read / 2 Sync Write
// Write ports: Port 0 (FP_PIPE), Port 1 (LSU).
//
// Bypass: both write ports come from registered pipeline stages when
// UNIT_LATENCY_MODE == 0, so they are bypassed to the read ports (the FPU
// result in FP3 is needed by a consumer issuing in the same cycle). In
// unit-latency mode both units are combinational pass-throughs, so the bypass
// is switched off to avoid a zero-delay loop (e.g. FADD F1,F1,F2).
// ============================================================================
module regfile_fp_dual #(
    parameter UNIT_LATENCY_MODE = 0
) (
    input  wire        clk,
    input  wire        rst,
    input  wire [3:0]  raddr0a,
    input  wire [3:0]  raddr0b,
    input  wire [3:0]  raddr1a,
    input  wire [3:0]  raddr1b,
    output wire [31:0] rdata0a,
    output wire [31:0] rdata0b,
    output wire [31:0] rdata1a,
    output wire [31:0] rdata1b,
    input  wire        we0,
    input  wire [3:0]  waddr0,
    input  wire [31:0] wdata0,
    input  wire        we1,
    input  wire [3:0]  waddr1,
    input  wire [31:0] wdata1
);
    reg [31:0] regs [0:15];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1) begin
                regs[i] <= 32'h0000_0000;
            end
        end else begin
            if (we0) regs[waddr0] <= wdata0;
            if (we1) regs[waddr1] <= wdata1;
        end
    end

    wire byp0 = (UNIT_LATENCY_MODE == 0) && we0;
    wire byp1 = (UNIT_LATENCY_MODE == 0) && we1;

    assign rdata0a = (byp1 && (waddr1 == raddr0a)) ? wdata1 :
                     (byp0 && (waddr0 == raddr0a)) ? wdata0 : regs[raddr0a];
    assign rdata0b = (byp1 && (waddr1 == raddr0b)) ? wdata1 :
                     (byp0 && (waddr0 == raddr0b)) ? wdata0 : regs[raddr0b];
    assign rdata1a = (byp1 && (waddr1 == raddr1a)) ? wdata1 :
                     (byp0 && (waddr0 == raddr1a)) ? wdata0 : regs[raddr1a];
    assign rdata1b = (byp1 && (waddr1 == raddr1b)) ? wdata1 :
                     (byp0 && (waddr0 == raddr1b)) ? wdata0 : regs[raddr1b];
endmodule
