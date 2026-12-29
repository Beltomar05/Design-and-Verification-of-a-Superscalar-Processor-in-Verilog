// ============================================================================
// decoder.v — Pure Combinational ECE447-RISC32 Instruction Decoder
// Fixed register fields: rd=[25:22], rs1=[21:18], rs2=[17:14].
// Unified 5-bit reg ID: {is_fp, reg_idx[3:0]} (0=R0, 16=F0).
// ============================================================================
`include "ece447_defs.vh"

module decoder (
    input  wire [31:0] instr,
    output wire [3:0]  rd,
    output wire [3:0]  rs1,
    output wire [3:0]  rs2,
    output wire [4:0]  rd_id,
    output wire [4:0]  rs1_id,
    output wire [4:0]  rs2_id,
    output reg         use_rs1,
    output reg         use_rs2,
    output reg         rs1_is_fp,
    output reg         rs2_is_fp,
    output reg         dst_is_fp,
    output reg         reg_write,
    output reg         mem_read,
    output reg         mem_write,
    output reg         mem_to_reg,
    output reg         alu_src_imm,
    output reg         alu_use_shamt,
    output reg         is_fp_op,
    output reg  [3:0]  alu_op,
    output reg  [1:0]  fp_op,
    output reg  [2:0]  branch_type,
    output reg         is_halt,
    output reg         is_nop,
    output reg  [31:0] imm_ext,
    output wire [4:0]  shamt
);
    wire [5:0] opcode = instr[31:26];
    wire [5:0] funct  = instr[13:8];

    assign rd    = instr[25:22];
    assign rs1   = instr[21:18];
    assign rs2   = instr[17:14];
    assign shamt = instr[4:0];

    assign rd_id  = {dst_is_fp, rd};
    assign rs1_id = {rs1_is_fp, rs1};
    assign rs2_id = {rs2_is_fp, rs2};

    wire [31:0] imm18_ext = {{14{instr[17]}}, instr[17:0]};
    wire [31:0] imm14_ext = {{18{instr[13]}}, instr[13:0]};
    wire [31:0] imm22_ext = {{10{instr[21]}}, instr[21:0]};

    always @(*) begin
        // Safe defaults (NOP behavior)
        use_rs1       = 1'b0;
        use_rs2       = 1'b0;
        rs1_is_fp     = 1'b0;
        rs2_is_fp     = 1'b0;
        dst_is_fp     = 1'b0;
        reg_write     = 1'b0;
        mem_read      = 1'b0;
        mem_write     = 1'b0;
        mem_to_reg    = 1'b0;
        alu_src_imm   = 1'b0;
        alu_use_shamt = 1'b0;
        is_fp_op      = 1'b0;
        alu_op        = `ALU_ADD;
        fp_op         = `FP_ADD;
        branch_type   = `BR_NONE;
        is_halt       = 1'b0;
        is_nop        = 1'b0;
        imm_ext       = 32'h0000_0000;

        case (opcode)
            `OP_NOP: begin
                is_nop = 1'b1;
            end

            `OP_RTYPE: begin
                use_rs1   = 1'b1;
                reg_write = 1'b1;
                case (funct)
                    `FN_ADD:  begin use_rs2 = 1'b1; alu_op = `ALU_ADD; end
                    `FN_SUB:  begin use_rs2 = 1'b1; alu_op = `ALU_SUB; end
                    `FN_AND:  begin use_rs2 = 1'b1; alu_op = `ALU_AND; end
                    `FN_OR:   begin use_rs2 = 1'b1; alu_op = `ALU_OR;  end
                    `FN_XOR:  begin use_rs2 = 1'b1; alu_op = `ALU_XOR; end
                    `FN_SLL:  begin use_rs2 = 1'b1; alu_op = `ALU_SLL; end
                    `FN_SRL:  begin use_rs2 = 1'b1; alu_op = `ALU_SRL; end
                    `FN_SRA:  begin use_rs2 = 1'b1; alu_op = `ALU_SRA; end
                    `FN_SLLI: begin alu_use_shamt = 1'b1; alu_op = `ALU_SLL; end
                    `FN_SRLI: begin alu_use_shamt = 1'b1; alu_op = `ALU_SRL; end
                    `FN_SRAI: begin alu_use_shamt = 1'b1; alu_op = `ALU_SRA; end
                    `FN_SLT:  begin use_rs2 = 1'b1; alu_op = `ALU_SLT; end
                    `FN_MUL:  begin use_rs2 = 1'b1; alu_op = `ALU_MUL; end
                    default:  begin use_rs1 = 1'b0; reg_write = 1'b0; is_nop = 1'b1; end
                endcase
            end

            `OP_ADDI: begin
                use_rs1     = 1'b1;
                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                alu_op      = `ALU_ADD;
                imm_ext     = imm18_ext;
            end

            `OP_MULI: begin
                use_rs1     = 1'b1;
                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                alu_op      = `ALU_MUL;
                imm_ext     = imm18_ext;
            end

            `OP_FPR: begin
                is_fp_op  = 1'b1;
                rs1_is_fp = 1'b1;
                rs2_is_fp = 1'b1;
                dst_is_fp = 1'b1;
                use_rs1   = 1'b1;
                use_rs2   = 1'b1;
                reg_write = 1'b1;
                case (funct)
                    `FN_FADD: fp_op = `FP_ADD;
                    `FN_FSUB: fp_op = `FP_SUB;
                    `FN_FMUL: fp_op = `FP_MUL;
                    default: begin
                        is_fp_op  = 1'b0;
                        use_rs1   = 1'b0;
                        use_rs2   = 1'b0;
                        reg_write = 1'b0;
                        is_nop    = 1'b1;
                    end
                endcase
            end

            `OP_LW: begin
                use_rs1     = 1'b1;
                reg_write   = 1'b1;
                mem_read    = 1'b1;
                mem_to_reg  = 1'b1;
                alu_src_imm = 1'b1;
                alu_op      = `ALU_ADD;
                imm_ext     = imm18_ext;
            end

            `OP_SW: begin
                use_rs1     = 1'b1;
                use_rs2     = 1'b1;
                mem_write   = 1'b1;
                alu_src_imm = 1'b1;
                alu_op      = `ALU_ADD;
                imm_ext     = imm14_ext;
            end

            `OP_FLW: begin
                use_rs1     = 1'b1;
                dst_is_fp   = 1'b1;
                reg_write   = 1'b1;
                mem_read    = 1'b1;
                mem_to_reg  = 1'b1;
                alu_src_imm = 1'b1;
                alu_op      = `ALU_ADD;
                imm_ext     = imm18_ext;
            end

            `OP_FSW: begin
                use_rs1     = 1'b1;
                use_rs2     = 1'b1;
                rs2_is_fp   = 1'b1;
                mem_write   = 1'b1;
                alu_src_imm = 1'b1;
                alu_op      = `ALU_ADD;
                imm_ext     = imm14_ext;
            end

            `OP_BEQ: begin
                use_rs1     = 1'b1;
                use_rs2     = 1'b1;
                branch_type = `BR_BEQ;
                imm_ext     = imm14_ext;
            end

            `OP_BNE: begin
                use_rs1     = 1'b1;
                use_rs2     = 1'b1;
                branch_type = `BR_BNE;
                imm_ext     = imm14_ext;
            end

            `OP_BGEZ: begin
                use_rs1     = 1'b1;
                use_rs2     = 1'b0;
                branch_type = `BR_BGEZ;
                imm_ext     = imm14_ext;
            end

            `OP_BLT: begin
                use_rs1     = 1'b1;
                use_rs2     = 1'b1;
                branch_type = `BR_BLT;
                imm_ext     = imm14_ext;
            end

            `OP_JMP: begin
                branch_type = `BR_JMP;
                imm_ext     = imm22_ext;
            end

            `OP_HALT: begin
                is_halt = 1'b1;
            end

            default: begin
                is_nop = 1'b1;
            end
        endcase
    end
endmodule
