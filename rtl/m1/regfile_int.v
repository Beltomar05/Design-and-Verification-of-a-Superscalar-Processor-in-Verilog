// ============================================================================
// regfile_int.v — 16x32-bit Integer Register File (R0 hardwired to 0)
// Includes internal WB-to-ID bypass for same-cycle write/read.
// ============================================================================
module regfile_int (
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
        end else if (we && (waddr != 4'd0)) begin
            regs[waddr] <= wdata;
        end
    end

    assign rdata1 = (raddr1 == 4'd0) ? 32'h0000_0000 :
                    (we && (waddr == raddr1)) ? wdata :
                    regs[raddr1];

    assign rdata2 = (raddr2 == 4'd0) ? 32'h0000_0000 :
                    (we && (waddr == raddr2)) ? wdata :
                    regs[raddr2];
endmodule
