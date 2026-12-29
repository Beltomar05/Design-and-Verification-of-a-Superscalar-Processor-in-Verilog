// ============================================================================
// imem_dual.v -- Dual-Read-Port Instruction Memory (Combinational Read)
// Reuses ECE447-RISC32 32-bit word-addressed convention; out-of-range = NOP.
// ============================================================================
module imem_dual #(
    parameter WORDS = 1024,
    parameter INIT_FILE = ""
) (
    input  wire [31:0] addr0,
    input  wire [31:0] addr1,
    output wire [31:0] rdata0,
    output wire [31:0] rdata1
);
    reg [31:0] mem [0:WORDS-1];
    integer i;

    initial begin
        for (i = 0; i < WORDS; i = i + 1) begin
            mem[i] = 32'h0000_0000; // NOP
        end
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    wire [31:0] idx0 = {2'b00, addr0[31:2]};
    wire [31:0] idx1 = {2'b00, addr1[31:2]};
    assign rdata0 = (idx0 < WORDS) ? mem[idx0] : 32'h0000_0000;
    assign rdata1 = (idx1 < WORDS) ? mem[idx1] : 32'h0000_0000;
endmodule
