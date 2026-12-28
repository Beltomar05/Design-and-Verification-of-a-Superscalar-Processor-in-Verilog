// ============================================================================
// regfile_int_dual.v -- 16x32-bit Integer RF (R0=0), 4 Async Read / 3 Sync Write
// Write priority (oldest -> youngest): Port 2 (LSU) < Port 0 (ALU0) < Port 1 (ALU1)
//
// Bypass (fix for the M2 combinational self-bypass loop):
//   * ALU0/ALU1 results (we0/we1) are NOT bypassed. They are computed from these
//     read ports in the same cycle, so bypassing them made a zero-delay loop
//     (rdata -> alu -> wdata -> rdata) for e.g. ADD R4,R4,R7. No bypass is
//     needed: the result is written at the clock edge and the next cycle reads
//     the register array; a same-cycle consumer is already blocked by pair_raw.
//   * The LSU result (we2) comes from a registered stage when
//     UNIT_LATENCY_MODE == 0, so it is safe to bypass. In unit-latency mode the
//     LSU is a combinational pass-through, so the bypass is switched off.
// ============================================================================
module regfile_int_dual #(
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
    input  wire [31:0] wdata1,
    input  wire        we2,
    input  wire [3:0]  waddr2,
    input  wire [31:0] wdata2
);
    reg [31:0] regs [0:15];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1) begin
                regs[i] <= 32'h0000_0000;
            end
        end else begin
            // Oldest -> youngest non-blocking priority
            if (we2 && (waddr2 != 4'd0)) regs[waddr2] <= wdata2;
            if (we0 && (waddr0 != 4'd0)) regs[waddr0] <= wdata0;
            if (we1 && (waddr1 != 4'd0)) regs[waddr1] <= wdata1;
        end
    end

    wire byp2 = (UNIT_LATENCY_MODE == 0) && we2 && (waddr2 != 4'd0);

    assign rdata0a = (raddr0a == 4'd0)              ? 32'h0000_0000 :
                     (byp2 && (waddr2 == raddr0a))  ? wdata2 : regs[raddr0a];
    assign rdata0b = (raddr0b == 4'd0)              ? 32'h0000_0000 :
                     (byp2 && (waddr2 == raddr0b))  ? wdata2 : regs[raddr0b];
    assign rdata1a = (raddr1a == 4'd0)              ? 32'h0000_0000 :
                     (byp2 && (waddr2 == raddr1a))  ? wdata2 : regs[raddr1a];
    assign rdata1b = (raddr1b == 4'd0)              ? 32'h0000_0000 :
                     (byp2 && (waddr2 == raddr1b))  ? wdata2 : regs[raddr1b];
endmodule
