// ============================================================================
// alu_int.v — Pure Combinational 32-bit Integer ALU
// Supports ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT (signed), MUL (low 32).
// ============================================================================
`include "ece447_defs.vh"

module alu_int (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_op,
    output reg  [31:0] result
);
    wire [63:0] mul_prod = a * b;

    always @(*) begin
        case (alu_op)
            `ALU_ADD: result = a + b;
            `ALU_SUB: result = a - b;
            `ALU_AND: result = a & b;
            `ALU_OR:  result = a | b;
            `ALU_XOR: result = a ^ b;
            `ALU_SLL: result = a << b[4:0];
            `ALU_SRL: result = a >> b[4:0];
            `ALU_SRA: result = $signed(a) >>> b[4:0];
            `ALU_SLT: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            `ALU_MUL: result = mul_prod[31:0];
            default:  result = 32'h0000_0000;
        endcase
    end
endmodule
