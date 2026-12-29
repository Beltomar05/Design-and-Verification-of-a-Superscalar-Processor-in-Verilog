// ============================================================================
// imem.v — Behavioral Separate Instruction Memory (Combinational Read)
// ============================================================================
module imem #(
    parameter WORDS = 1024,
    parameter INIT_FILE = ""
) (
    input  wire [31:0] addr,
    output wire [31:0] rdata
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

    wire [31:0] word_idx = {2'b00, addr[31:2]};
    assign rdata = (word_idx < WORDS) ? mem[word_idx] : 32'h0000_0000;
endmodule
