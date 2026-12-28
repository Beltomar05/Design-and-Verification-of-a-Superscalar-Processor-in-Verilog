// ============================================================================
// regfile_fp.v — 16x32-bit Floating-Point Register File (F0 IS writable)
// Includes internal WB-to-ID bypass for same-cycle write/read.
// ============================================================================
module regfile_fp (
    input  wire        clk,
    input  wire        rst,
    input  wire [3:0]  raddr1,
    input  wire [3:0]  raddr2,
    output wire [31:0] rdata1,
    output wire [31:0] rdata2,
    input  wire        we,
    input  wire [3:0]  waddr,
    input  wire [31:0] wdata
);
    reg [31:0] regs [0:15];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1) begin
                regs[i] <= 32'h0000_0000;
            end
        end else if (we) begin
            regs[waddr] <= wdata;
        end
    end

    assign rdata1 = (we && (waddr == raddr1)) ? wdata : regs[raddr1];
    assign rdata2 = (we && (waddr == raddr2)) ? wdata : regs[raddr2];
endmodule
