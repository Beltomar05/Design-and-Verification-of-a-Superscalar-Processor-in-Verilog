// ============================================================================
// ece447_defs.vh — Shared ECE447-RISC32 ISA & Pipeline Control Definitions
// Standard: Verilog-2001 (compatible with iverilog -g2005 & EDA Playground)
// ============================================================================
`ifndef ECE447_DEFS_VH
`define ECE447_DEFS_VH

// Opcodes (instr[31:26])
`define OP_NOP      6'h00
`define OP_RTYPE    6'h01
`define OP_ADDI     6'h02
`define OP_MULI     6'h03
`define OP_FPR      6'h04
`define OP_LW       6'h08
`define OP_SW       6'h09
`define OP_FLW      6'h0A
`define OP_FSW      6'h0B
`define OP_BEQ      6'h10
`define OP_BNE      6'h11
`define OP_BGEZ     6'h12
`define OP_BLT      6'h13
`define OP_JMP      6'h18
`define OP_HALT     6'h3F

// Integer R-type funct codes (instr[13:8])
`define FN_ADD      6'h00
`define FN_SUB      6'h01
`define FN_AND      6'h02
`define FN_OR       6'h03
`define FN_XOR      6'h04
`define FN_SLL      6'h05
`define FN_SRL      6'h06
`define FN_SRA      6'h07
`define FN_SLLI     6'h08
`define FN_SRLI     6'h09
`define FN_SRAI     6'h0A
`define FN_SLT      6'h0B
`define FN_MUL      6'h10

// FP R-type funct codes (instr[13:8])
`define FN_FADD     6'h00
`define FN_FSUB     6'h01
`define FN_FMUL     6'h02

// Internal Integer ALU operations (alu_op[3:0])
`define ALU_ADD     4'd0
`define ALU_SUB     4'd1
`define ALU_AND     4'd2
`define ALU_OR      4'd3
`define ALU_XOR     4'd4
`define ALU_SLL     4'd5
`define ALU_SRL     4'd6
`define ALU_SRA     4'd7
`define ALU_SLT     4'd8
`define ALU_MUL     4'd9

// Internal FP ALU operations (fp_op[1:0])
`define FP_ADD      2'd0
`define FP_SUB      2'd1
`define FP_MUL      2'd2

// Branch / Jump types (branch_type[2:0])
`define BR_NONE     3'd0
`define BR_BEQ      3'd1
`define BR_BNE      3'd2
`define BR_BGEZ     3'd3
`define BR_BLT      3'd4
`define BR_JMP      3'd5

// Forwarding mux select (fwd_a/fwd_b[1:0])
`define FWD_NONE    2'd0
`define FWD_EX_MEM  2'd1
`define FWD_MEM_WB  2'd2

// Special instructions
`define INSTR_NOP   32'h0000_0000
`define INSTR_HALT  32'hFC00_0000

`endif
