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

// --- M1_Specification_and_Scalar_Baseline/outputs/rtl/decoder.v ---
// ============================================================================
// decoder.v — Pure Combinational ECE447-RISC32 Instruction Decoder
// Fixed register fields: rd=[25:22], rs1=[21:18], rs2=[17:14].
// Unified 5-bit reg ID: {is_fp, reg_idx[3:0]} (0=R0, 16=F0).
// ============================================================================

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

// --- M1_Specification_and_Scalar_Baseline/outputs/rtl/alu_int.v ---
// ============================================================================
// alu_int.v — Pure Combinational 32-bit Integer ALU
// Supports ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT (signed), MUL (low 32).
// ============================================================================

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

// --- M1_Specification_and_Scalar_Baseline/outputs/rtl/alu_fp.v ---
// ============================================================================
// alu_fp.v — Simplified IEEE-754 Binary32 FP ALU (Synthesizable Verilog-2001)
// Supports FADD, FSUB, FMUL.
// Conventions (matched bit-for-bit in Python golden ISS):
//   - Normalized numbers: 1 <= exp <= 254 (implicit leading 1)
//   - exp == 0 treated as canonical +0.0 (32'h0000_0000)
//   - Round toward zero (truncation)
//   - Overflow saturates to {sign, 8'hFE, 23'h7FFFFF}
//   - Underflow flushes to 32'h0000_0000
// ============================================================================

module alu_fp (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [1:0]  fp_op,
    output reg  [31:0] result
);
    reg        sa, sb, eff_sb, za, zb;
    reg [7:0]  ea, eb;
    reg [23:0] ma, mb;

    reg        big_s, sml_s;
    reg [7:0]  big_e, sml_e, diff_e;
    reg [23:0] big_m, sml_m, aligned_sml;
    reg [24:0] sum_m;
    reg [23:0] diff_m, norm_m;
    reg [8:0]  norm_e;
    reg [4:0]  lz;
    reg        found;
    reg        res_s;

    reg [47:0] prod;
    reg [10:0] raw_e;
    reg [23:0] mul_m;
    integer    i;

    always @(*) begin
        sa = a[31];
        ea = a[30:23];
        sb = b[31];
        eb = b[30:23];
        eff_sb = (fp_op == `FP_SUB) ? ~sb : sb;

        za = (ea == 8'd0);
        zb = (eb == 8'd0);
        ma = za ? 24'd0 : {1'b1, a[22:0]};
        mb = zb ? 24'd0 : {1'b1, b[22:0]};

        // Defaults to avoid inferred latches
        big_s       = 1'b0;
        sml_s       = 1'b0;
        big_e       = 8'd0;
        sml_e       = 8'd0;
        diff_e      = 8'd0;
        big_m       = 24'd0;
        sml_m       = 24'd0;
        aligned_sml = 24'd0;
        sum_m       = 25'd0;
        diff_m      = 24'd0;
        norm_m      = 24'd0;
        norm_e      = 9'd0;
        lz          = 5'd0;
        found       = 1'b0;
        res_s       = 1'b0;
        prod        = 48'd0;
        raw_e       = 11'd0;
        mul_m       = 24'd0;
        result      = 32'h0000_0000;

        if (fp_op == `FP_MUL) begin
            if (za || zb) begin
                result = 32'h0000_0000;
            end else begin
                res_s = sa ^ sb;
                prod  = ma * mb;
                if (prod[47]) begin
                    mul_m = prod[47:24];
                    raw_e = {3'b000, ea} + {3'b000, eb} + 11'd1 - 11'd127;
                end else begin
                    mul_m = prod[46:23];
                    raw_e = {3'b000, ea} + {3'b000, eb} - 11'd127;
                end

                if ($signed(raw_e) <= 0) begin
                    result = 32'h0000_0000;
                end else if ($signed(raw_e) >= 255) begin
                    result = {res_s, 8'hFE, 23'h7FFFFF};
                end else begin
                    result = {res_s, raw_e[7:0], mul_m[22:0]};
                end
            end
        end else begin
            // FADD / FSUB
            if (za && zb) begin
                result = 32'h0000_0000;
            end else if (za) begin
                result = {eff_sb, eb, b[22:0]};
            end else if (zb) begin
                result = {sa, ea, a[22:0]};
            end else begin
                if ((ea > eb) || ((ea == eb) && (ma >= mb))) begin
                    big_s = sa;
                    big_e = ea;
                    big_m = ma;
                    sml_s = eff_sb;
                    sml_e = eb;
                    sml_m = mb;
                end else begin
                    big_s = eff_sb;
                    big_e = eb;
                    big_m = mb;
                    sml_s = sa;
                    sml_e = ea;
                    sml_m = ma;
                end

                diff_e = big_e - sml_e;
                if (diff_e >= 8'd24) begin
                    aligned_sml = 24'd0;
                end else begin
                    aligned_sml = sml_m >> diff_e;
                end

                res_s = big_s;
                if (big_s == sml_s) begin
                    sum_m = {1'b0, big_m} + {1'b0, aligned_sml};
                    if (sum_m[24]) begin
                        norm_m = sum_m[24:1];
                        norm_e = {1'b0, big_e} + 9'd1;
                    end else begin
                        norm_m = sum_m[23:0];
                        norm_e = {1'b0, big_e};
                    end

                    if (norm_e >= 9'd255) begin
                        result = {res_s, 8'hFE, 23'h7FFFFF};
                    end else begin
                        result = {res_s, norm_e[7:0], norm_m[22:0]};
                    end
                end else begin
                    diff_m = big_m - aligned_sml;
                    if (diff_m == 24'd0) begin
                        result = 32'h0000_0000;
                    end else begin
                        lz    = 5'd0;
                        found = 1'b0;
                        for (i = 23; i >= 0; i = i - 1) begin
                            if (!found && diff_m[i]) begin
                                lz    = 23 - i;
                                found = 1'b1;
                            end
                        end
                        norm_m = diff_m << lz;
                        if ({1'b0, big_e} > {4'd0, lz}) begin
                            norm_e = {1'b0, big_e} - {4'd0, lz};
                            result = {res_s, norm_e[7:0], norm_m[22:0]};
                        end else begin
                            result = 32'h0000_0000;
                        end
                    end
                end
            end
        end
    end
endmodule

// --- M1_Specification_and_Scalar_Baseline/outputs/rtl/dmem.v ---
// ============================================================================
// dmem.v — Behavioral Separate Data Memory (Comb Read, Sync Write)
// ============================================================================
module dmem #(
    parameter WORDS = 1024,
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        we,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output wire [31:0] rdata
);
    reg [31:0] mem [0:WORDS-1];
    integer i;

    initial begin
        for (i = 0; i < WORDS; i = i + 1) begin
            mem[i] = 32'h0000_0000;
        end
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    wire [31:0] word_idx = {2'b00, addr[31:2]};
    assign rdata = (word_idx < WORDS) ? mem[word_idx] : 32'h0000_0000;

    always @(posedge clk) begin
        if (we && (word_idx < WORDS)) begin
            mem[word_idx] <= wdata;
        end
    end
endmodule

// --- M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/imem_dual.v ---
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

// --- M3_Register_Renaming_and_Out_of_Order/outputs/rtl/fetch_m3.v ---
// ============================================================================
// fetch_m3.v -- 2-wide fetch unit with static prediction and a fetch queue (M3)
// ----------------------------------------------------------------------------
// Each cycle reads two consecutive instructions (PC, PC+4) from imem_dual and
// appends them to an instruction queue that feeds rename/dispatch.
//
// Static prediction by pre-decoding the opcode in fetch:
//   * JMP                                  : always taken (target is exact)
//   * conditional branch, negative offset  : taken if BTFN = 1 (loop back-edge)
//   * conditional branch, positive offset  : not taken
//   * BTFN = 0                             : every conditional branch not taken
// A predicted-taken branch in slot 0 discards slot 1 and fetch continues at
// the target in the next cycle (no bubble). The predicted direction travels
// with the instruction ('pt') so the back end can detect a misprediction.
// Branch target (ECE447-RISC32): PC + 4 + (sign_ext(imm) << 2).
//
// 'redirect' empties the queue and restarts fetch at redirect_pc next cycle.
// ============================================================================

module fetch_m3 #(
    parameter BTFN  = 1,
    parameter FQ_SZ = 8,        // power of two
    parameter FQW   = 3         // log2(FQ_SZ)
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        stop,
    input  wire        redirect,
    input  wire [31:0] redirect_pc,
    output wire [31:0] imem_addr0,
    output wire [31:0] imem_addr1,
    input  wire [31:0] imem_data0,
    input  wire [31:0] imem_data1,
    input  wire [1:0]  deq,               // instructions taken by dispatch this cycle
    output wire        h0_valid,
    output wire [31:0] h0_inst,
    output wire [31:0] h0_pc,
    output wire        h0_pt,
    output wire [15:0] h0_seq,
    output wire        h1_valid,
    output wire [31:0] h1_inst,
    output wire [31:0] h1_pc,
    output wire        h1_pt,
    output wire [15:0] h1_seq
);
    reg [31:0]    pc;
    reg [15:0]    seq;                      // dynamic sequence number (traces only)
    reg [31:0]    q_inst [0:FQ_SZ-1];
    reg [31:0]    q_pc   [0:FQ_SZ-1];
    reg           q_pt   [0:FQ_SZ-1];
    reg [15:0]    q_seq  [0:FQ_SZ-1];
    reg [FQW-1:0] head, tail;
    reg [FQW:0]   count;

    assign imem_addr0 = pc;
    assign imem_addr1 = pc + 32'd4;

    // ---------------- pre-decode / prediction ----------------
    wire [5:0] op0 = imem_data0[31:26];
    wire [5:0] op1 = imem_data1[31:26];
    wire cbr0 = (op0 == `OP_BEQ) || (op0 == `OP_BNE) || (op0 == `OP_BGEZ) || (op0 == `OP_BLT);
    wire cbr1 = (op1 == `OP_BEQ) || (op1 == `OP_BNE) || (op1 == `OP_BGEZ) || (op1 == `OP_BLT);
    wire jmp0 = (op0 == `OP_JMP);
    wire jmp1 = (op1 == `OP_JMP);
    wire take0 = jmp0 || (BTFN != 0 && cbr0 && imem_data0[13]);
    wire take1 = jmp1 || (BTFN != 0 && cbr1 && imem_data1[13]);
    wire [31:0] off0 = jmp0 ? {{8{imem_data0[21]}}, imem_data0[21:0], 2'b00}
                            : {{16{imem_data0[13]}}, imem_data0[13:0], 2'b00};
    wire [31:0] off1 = jmp1 ? {{8{imem_data1[21]}}, imem_data1[21:0], 2'b00}
                            : {{16{imem_data1[13]}}, imem_data1[13:0], 2'b00};
    wire [31:0] tgt0 = pc + 32'd4 + off0;
    wire [31:0] tgt1 = pc + 32'd8 + off1;

    wire [FQW+1:0] free_after = FQ_SZ - count + deq;
    wire           do_fetch   = !stop && !redirect && (free_after >= 2);
    wire [1:0]     n_push     = !do_fetch ? 2'd0 : (take0 ? 2'd1 : 2'd2);
    wire [31:0]    next_pc    = take0 ? tgt0 : (take1 ? tgt1 : pc + 32'd8);

    // ---------------- queue head ----------------
    wire [FQW-1:0] head1 = head + 1'b1;
    assign h0_valid = (count >= 1);
    assign h1_valid = (count >= 2);
    assign h0_inst  = q_inst[head];   assign h0_pc = q_pc[head];   assign h0_pt = q_pt[head];
    assign h1_inst  = q_inst[head1];  assign h1_pc = q_pc[head1];  assign h1_pt = q_pt[head1];
    assign h0_seq   = q_seq[head];    assign h1_seq = q_seq[head1];

    always @(posedge clk) begin
        if (rst) begin
            pc <= 32'd0; seq <= 16'd0; head <= 0; tail <= 0; count <= 0;
        end else if (redirect) begin
            pc <= redirect_pc; head <= 0; tail <= 0; count <= 0;
        end else begin
            if (n_push >= 2'd1) begin
                q_inst[tail] <= imem_data0; q_pc[tail] <= pc; q_pt[tail] <= take0; q_seq[tail] <= seq;
            end
            if (n_push == 2'd2) begin
                q_inst[tail + 1'b1] <= imem_data1; q_pc[tail + 1'b1] <= pc + 32'd4;
                q_pt[tail + 1'b1]   <= take1;      q_seq[tail + 1'b1] <= seq + 16'd1;
            end
            if (do_fetch) pc <= next_pc;
            seq   <= seq + n_push;
            tail  <= tail + n_push;
            head  <= head + deq;
            count <= count + n_push - deq;
        end
    end
endmodule

// --- M3_Register_Renaming_and_Out_of_Order/outputs/rtl/fp_pipe_m3.v ---
// ============================================================================
// fp_pipe_m3.v -- pipelined FP ALU for the out-of-order core (wraps M1 alu_fp)
// ----------------------------------------------------------------------------
// Accepts one FADD/FSUB/FMUL per cycle. An operation presented on in_* in
// cycle t (its issue cycle) appears on out_* in cycle t+LAT.
// wake_* shows the same operation one cycle earlier (t+LAT-1; for LAT = 1
// that is the issue cycle itself), so dependants can be woken in time to
// issue exactly when the result reaches the bypass network.
// The arithmetic is the verified M1 alu_fp (combinational) evaluated when the
// operation enters; LAT register stages model a LAT-stage pipelined unit.
// 'flush' kills everything in flight (branch misprediction recovery).
// ============================================================================
module fp_pipe_m3 #(
    parameter LAT  = 3,        // >= 1
    parameter TAGW = 12
) (
    input  wire            clk,
    input  wire            rst,
    input  wire            flush,
    input  wire            in_valid,
    input  wire [1:0]      in_fp_op,
    input  wire [31:0]     in_a,
    input  wire [31:0]     in_b,
    input  wire [TAGW-1:0] in_tag,
    output wire            wake_valid,
    output wire [TAGW-1:0] wake_tag,
    output wire            out_valid,
    output wire [31:0]     out_res,
    output wire [TAGW-1:0] out_tag
);
    wire [31:0] res_in;
    alu_fp u_alu_fp (.a(in_a), .b(in_b), .fp_op(in_fp_op), .result(res_in));

    reg            v [1:LAT];
    reg [31:0]     r [1:LAT];
    reg [TAGW-1:0] t [1:LAT];
    integer i;
    always @(posedge clk) begin
        if (rst || flush) begin
            for (i = 1; i <= LAT; i = i + 1) v[i] <= 1'b0;
        end else begin
            v[1] <= in_valid;
            for (i = 2; i <= LAT; i = i + 1) v[i] <= v[i-1];
        end
        r[1] <= res_in;
        t[1] <= in_tag;
        for (i = 2; i <= LAT; i = i + 1) begin
            r[i] <= r[i-1];
            t[i] <= t[i-1];
        end
    end

    assign out_valid = v[LAT];
    assign out_res   = r[LAT];
    assign out_tag   = t[LAT];
    generate
        if (LAT == 1) begin : g_w1
            assign wake_valid = in_valid;
            assign wake_tag   = in_tag;
        end else begin : g_wn
            assign wake_valid = v[LAT-1];
            assign wake_tag   = t[LAT-1];
        end
    endgenerate
endmodule

// --- M3_Register_Renaming_and_Out_of_Order/outputs/rtl/superscalar_cpu_m3.v ---
// ============================================================================
// superscalar_cpu_m3.v -- Milestone 3: 2-way out-of-order core (Policy C)
// ----------------------------------------------------------------------------
// Pipeline
//   Fetch(2) -> [fetch queue] -> Decode/Rename/Dispatch(2) -> Issue (wakeup +
//   oldest-first select) -> Execute -> Write-back (result buses) -> Commit(2)
//
// Reuses the verified M1 decoder (x2), alu_int (x NUM_INT_ALUS), alu_fp (in
// fp_pipe_m3) and dmem, and the M2 imem_dual, all unchanged.
//
// Register renaming (MIPS R10000 style, unified integer + FP name space)
//   * Architectural IDs are the decoder's 5-bit {is_fp, idx}: 0..15 = R0..R15,
//     16..31 = F0..F15. R0 (ID 0) is never renamed: it always maps to P0,
//     which is never allocated, never written and always reads 0.
//   * rat  : speculative map arch -> phys (updated at dispatch)
//   * crat : committed map (updated at commit), used for misprediction recovery
//   * NPHYS = 32 + ROB_SIZE physical registers, so a free register always
//     exists for every ROB entry. The free list is a bitmap (spec_used); the
//     committed copy (commit_used) restores it on a flush.
//   * Each destination gets a fresh physical register; the previous mapping is
//     freed when the instruction commits. WAR and WAW therefore disappear and
//     only true RAW dependences remain (expressed as physical tags).
//   * Two instructions renamed in one cycle see each other: slot 1 reads slot
//     0's new register (intra-group RAW) and records it as its old mapping
//     (intra-group WAW).
//
// Scheduling
//   * Integer reservation stations (WINDOW_SIZE entries) feed NUM_INT_ALUS
//     ALUs (1..4); each cycle the oldest ready entries are selected.
//   * FP reservation stations (WINDOW_SIZE/2 entries) feed the pipelined FPU.
//   * Memory operations wait in an in-order load/store queue and issue one per
//     cycle to the LSU.
//   * Wakeup is timed so a dependant issues exactly when its operand reaches
//     the bypass network: ALU ops wake consumers in their own issue cycle
//     (back-to-back execution); the FPU one cycle before its result; a load
//     one cycle before its data.
//
// Memory
//   * LSU stage E1: address; stores write address + data into the store queue
//     (memory is only written at commit); loads read dmem and also take the
//     youngest matching entry of the store queue (store-to-load forwarding).
//     Because memory operations issue in order, every store in the store
//     queue is older than a load in E1.
//   * dmem (M1) has a single address port, so a store cannot commit in a cycle
//     in which a load is reading in E1.
//
// Branches
//   * Static prediction in fetch_m3 (backward taken / forward not taken when
//     BTFN = 1, otherwise always not taken; JMP always redirected in fetch).
//   * Branches execute on any ALU and record "mispredicted + correct next PC"
//     in the ROB. As soon as a mispredicted branch executes, fetch is
//     redirected to the correct path and dispatch is frozen (an older
//     mispredict found later takes over the redirect).
//   * When that branch reaches the ROB head the back end is flushed:
//     RAT := CRAT, free list := committed free list, all queues cleared.
//
// UNIT_LATENCY_MODE = 0 : ALU 1, LSU (load) 2, FPU 3 cycles
// UNIT_LATENCY_MODE = 1 : every unit 1 cycle (Sheet 4 comparison mode)
// ============================================================================

module superscalar_cpu_m3 #(
    parameter UNIT_LATENCY_MODE = 0,
    parameter NUM_INT_ALUS      = 2,     // 1..4
    parameter ROB_SIZE          = 16,    // power of two, 8..64
    parameter WINDOW_SIZE       = 8,     // integer RS entries; power of two, 4..32
    parameter BTFN              = 1,     // 1: backward-taken prediction, 0: not-taken
    parameter IMEM_WORDS        = 1024,
    parameter DMEM_WORDS        = 1024
) (
    input  wire        clk,
    input  wire        rst,
    output reg         halted,
    output reg  [31:0] cycle_count,
    output reg  [31:0] instr_committed
);
    localparam NPHYS = 32 + ROB_SIZE;
    localparam PW    = 7;                          // physical tag width (NPHYS <= 128)
    localparam RW    = $clog2(ROB_SIZE);
    localparam IQ_SZ = WINDOW_SIZE;
    localparam FQ_SZ = (WINDOW_SIZE / 2 < 2) ? 2 : WINDOW_SIZE / 2;
    localparam LQ_SZ = WINDOW_SIZE;
    localparam LW    = $clog2(LQ_SZ);
    localparam SQ_SZ = LQ_SZ;
    localparam FP_LAT = (UNIT_LATENCY_MODE != 0) ? 1 : 3;
    localparam LD_LAT = (UNIT_LATENCY_MODE != 0) ? 1 : 2;
    localparam NBUS  = 6;                          // ALU0..3, FPU, LSU result buses
    localparam FU_NONE = 2'd0, FU_ALU = 2'd1, FU_FPU = 2'd2, FU_LSU = 2'd3;

    integer i, j, k, b;

    // ======================================================================
    // Fetch + instruction memory
    // ======================================================================
    reg         flush;
    reg         fe_redirect;
    reg  [31:0] fe_pc;
    wire [1:0]  n_disp;
    wire [31:0] ia0, ia1, id0, id1;
    wire        h0_v, h1_v, h0_pt, h1_pt;
    wire [31:0] h0_inst, h1_inst, h0_pc, h1_pc;
    wire [15:0] h0_seq, h1_seq;

    imem_dual #(.WORDS(IMEM_WORDS)) u_imem (.addr0(ia0), .addr1(ia1), .rdata0(id0), .rdata1(id1));

    fetch_m3 #(.BTFN(BTFN)) u_fetch (
        .clk(clk), .rst(rst), .stop(halted), .redirect(fe_redirect), .redirect_pc(fe_pc),
        .imem_addr0(ia0), .imem_addr1(ia1), .imem_data0(id0), .imem_data1(id1),
        .deq(n_disp),
        .h0_valid(h0_v), .h0_inst(h0_inst), .h0_pc(h0_pc), .h0_pt(h0_pt), .h0_seq(h0_seq),
        .h1_valid(h1_v), .h1_inst(h1_inst), .h1_pc(h1_pc), .h1_pt(h1_pt), .h1_seq(h1_seq));

    // ======================================================================
    // Decode (two verified M1 decoders)
    // ======================================================================
    wire [3:0]  d0_rd, d0_rs1, d0_rs2, d1_rd, d1_rs1, d1_rs2;
    wire [4:0]  d0_rdid, d0_s1id, d0_s2id, d1_rdid, d1_s1id, d1_s2id;
    wire        d0_u1, d0_u2, d0_f1, d0_f2, d0_fd, d0_rw, d0_mr, d0_mw, d0_m2r, d0_si, d0_ss, d0_fp;
    wire        d1_u1, d1_u2, d1_f1, d1_f2, d1_fd, d1_rw, d1_mr, d1_mw, d1_m2r, d1_si, d1_ss, d1_fp;
    wire [3:0]  d0_aop, d1_aop;
    wire [1:0]  d0_fop, d1_fop;
    wire [2:0]  d0_bt, d1_bt;
    wire        d0_halt, d0_nop, d1_halt, d1_nop;
    wire [31:0] d0_imm, d1_imm;
    wire [4:0]  d0_sh, d1_sh;

    decoder u_dec0 (.instr(h0_inst), .rd(d0_rd), .rs1(d0_rs1), .rs2(d0_rs2),
        .rd_id(d0_rdid), .rs1_id(d0_s1id), .rs2_id(d0_s2id), .use_rs1(d0_u1), .use_rs2(d0_u2),
        .rs1_is_fp(d0_f1), .rs2_is_fp(d0_f2), .dst_is_fp(d0_fd), .reg_write(d0_rw),
        .mem_read(d0_mr), .mem_write(d0_mw), .mem_to_reg(d0_m2r), .alu_src_imm(d0_si),
        .alu_use_shamt(d0_ss), .is_fp_op(d0_fp), .alu_op(d0_aop), .fp_op(d0_fop),
        .branch_type(d0_bt), .is_halt(d0_halt), .is_nop(d0_nop), .imm_ext(d0_imm), .shamt(d0_sh));
    decoder u_dec1 (.instr(h1_inst), .rd(d1_rd), .rs1(d1_rs1), .rs2(d1_rs2),
        .rd_id(d1_rdid), .rs1_id(d1_s1id), .rs2_id(d1_s2id), .use_rs1(d1_u1), .use_rs2(d1_u2),
        .rs1_is_fp(d1_f1), .rs2_is_fp(d1_f2), .dst_is_fp(d1_fd), .reg_write(d1_rw),
        .mem_read(d1_mr), .mem_write(d1_mw), .mem_to_reg(d1_m2r), .alu_src_imm(d1_si),
        .alu_use_shamt(d1_ss), .is_fp_op(d1_fp), .alu_op(d1_aop), .fp_op(d1_fop),
        .branch_type(d1_bt), .is_halt(d1_halt), .is_nop(d1_nop), .imm_ext(d1_imm), .shamt(d1_sh));

    // derived per-slot information
    wire       de0 = d0_rw && (d0_rdid != 5'd0);       // has a destination (never R0)
    wire       de1 = d1_rw && (d1_rdid != 5'd0);
    wire       br0 = (d0_bt != `BR_NONE) && (d0_bt != `BR_JMP);   // conditional branch
    wire       br1 = (d1_bt != `BR_NONE) && (d1_bt != `BR_JMP);
    wire       st0 = d0_mw, st1 = d1_mw;
    wire [1:0] fu0 = d0_fp ? FU_FPU : (d0_mr || d0_mw) ? FU_LSU :
                     (br0 || d0_rw) ? FU_ALU : FU_NONE;   // NOP, JMP, HALT: no unit
    wire [1:0] fu1 = d1_fp ? FU_FPU : (d1_mr || d1_mw) ? FU_LSU :
                     (br1 || d1_rw) ? FU_ALU : FU_NONE;

    // ======================================================================
    // Rename state and physical register file
    // ======================================================================
    reg [PW-1:0] rat  [0:31];
    reg [PW-1:0] crat [0:31];
    reg          spec_used   [0:NPHYS-1];
    reg          commit_used [0:NPHYS-1];
    reg          pready      [0:NPHYS-1];
    reg [31:0]   prf         [0:NPHYS-1];

    // committed architectural value (testbench / debug only)
    function [31:0] arch_value(input integer a);
        arch_value = prf[crat[a]];
    endfunction

    // ======================================================================
    // Reorder buffer
    // ======================================================================
    reg          rob_done [0:ROB_SIZE-1];
    reg          rob_hasd [0:ROB_SIZE-1];
    reg [4:0]    rob_ad   [0:ROB_SIZE-1];      // architectural destination
    reg [PW-1:0] rob_pd   [0:ROB_SIZE-1];      // new physical destination
    reg [PW-1:0] rob_od   [0:ROB_SIZE-1];      // previous mapping (freed at commit)
    reg          rob_st   [0:ROB_SIZE-1];
    reg          rob_br   [0:ROB_SIZE-1];
    reg          rob_mp   [0:ROB_SIZE-1];
    reg          rob_halt [0:ROB_SIZE-1];
    reg [31:0]   rob_npc  [0:ROB_SIZE-1];
    reg [31:0]   rob_pc   [0:ROB_SIZE-1];
    reg [15:0]   rob_seq  [0:ROB_SIZE-1];
    reg [RW-1:0] rob_head, rob_tail;
    reg [RW:0]   rob_cnt;

    // ======================================================================
    // Integer reservation stations
    // ======================================================================
    reg          iq_v   [0:IQ_SZ-1];
    reg [3:0]    iq_aop [0:IQ_SZ-1];
    reg          iq_si  [0:IQ_SZ-1], iq_ss [0:IQ_SZ-1];
    reg [4:0]    iq_sh  [0:IQ_SZ-1];
    reg [2:0]    iq_bt  [0:IQ_SZ-1];
    reg [31:0]   iq_imm [0:IQ_SZ-1], iq_pc [0:IQ_SZ-1];
    reg          iq_pt  [0:IQ_SZ-1], iq_hasd [0:IQ_SZ-1];
    reg [PW-1:0] iq_s1  [0:IQ_SZ-1], iq_s2 [0:IQ_SZ-1], iq_pd [0:IQ_SZ-1];
    reg          iq_r1  [0:IQ_SZ-1], iq_r2 [0:IQ_SZ-1];
    reg [RW-1:0] iq_rob [0:IQ_SZ-1];

    // FP reservation stations
    reg          fq_v   [0:FQ_SZ-1];
    reg [1:0]    fq_op  [0:FQ_SZ-1];
    reg [PW-1:0] fq_s1  [0:FQ_SZ-1], fq_s2 [0:FQ_SZ-1], fq_pd [0:FQ_SZ-1];
    reg          fq_r1  [0:FQ_SZ-1], fq_r2 [0:FQ_SZ-1];
    reg [RW-1:0] fq_rob [0:FQ_SZ-1];

    // Load/store queue (in-order FIFO) and store queue
    reg          lq_ld  [0:LQ_SZ-1], lq_st [0:LQ_SZ-1], lq_hasd [0:LQ_SZ-1];
    reg [31:0]   lq_imm [0:LQ_SZ-1];
    reg [PW-1:0] lq_s1  [0:LQ_SZ-1], lq_s2 [0:LQ_SZ-1], lq_pd [0:LQ_SZ-1];
    reg          lq_r1  [0:LQ_SZ-1], lq_r2 [0:LQ_SZ-1];
    reg [RW-1:0] lq_rob [0:LQ_SZ-1];
    reg [LW-1:0] lq_sqi [0:LQ_SZ-1];
    reg [LW-1:0] lq_head, lq_tail;
    reg [LW:0]   lq_cnt;

    reg          sq_av   [0:SQ_SZ-1];          // address + data known (store executed)
    reg [31:0]   sq_addr [0:SQ_SZ-1], sq_data [0:SQ_SZ-1];
    reg [LW-1:0] sq_head, sq_tail;
    reg [LW:0]   sq_cnt;

    // ======================================================================
    // Integer execute stage (one register stage per ALU, then the M1 ALU)
    // ======================================================================
    reg          ax_v    [0:3];
    reg [3:0]    ax_aop  [0:3];
    reg [2:0]    ax_bt   [0:3];
    reg [31:0]   ax_a    [0:3], ax_b [0:3], ax_imm [0:3], ax_pc [0:3];
    reg          ax_si   [0:3], ax_ss [0:3], ax_pt [0:3], ax_hasd [0:3];
    reg [4:0]    ax_sh   [0:3];
    reg [PW-1:0] ax_pd   [0:3];
    reg [RW-1:0] ax_rob  [0:3];
    wire [31:0]  alu_res [0:3];
    reg          ax_tk   [0:3];                // branch condition true
    reg [31:0]   ax_npc  [0:3];                // correct next PC of a branch

    genvar g;
    generate for (g = 0; g < 4; g = g + 1) begin : g_alu
        wire [31:0] opb = ax_si[g] ? ax_imm[g] : ax_ss[g] ? {27'd0, ax_sh[g]} : ax_b[g];
        alu_int u_alu (.a(ax_a[g]), .b(opb), .alu_op(ax_aop[g]), .result(alu_res[g]));
        always @(*) begin
            case (ax_bt[g])
                `BR_BEQ:  ax_tk[g] = (ax_a[g] == ax_b[g]);
                `BR_BNE:  ax_tk[g] = (ax_a[g] != ax_b[g]);
                `BR_BGEZ: ax_tk[g] = !ax_a[g][31];
                `BR_BLT:  ax_tk[g] = ($signed(ax_a[g]) < $signed(ax_b[g]));
                default:  ax_tk[g] = 1'b0;
            endcase
            ax_npc[g] = ax_tk[g] ? (ax_pc[g] + 32'd4 + {ax_imm[g][29:0], 2'b00}) : (ax_pc[g] + 32'd4);
        end
    end endgenerate

    // ======================================================================
    // LSU: E1 (address, store queue, dmem read) and E2 (load result, LAT=2)
    // ======================================================================
    reg          e1_v, e1_ld, e1_st, e1_hasd;
    reg [31:0]   e1_a, e1_b, e1_imm;
    reg [PW-1:0] e1_pd;
    reg [RW-1:0] e1_rob;
    reg [LW-1:0] e1_sqi;
    reg          e2_v, e2_hasd;
    reg [31:0]   e2_data;
    reg [PW-1:0] e2_pd;
    reg [RW-1:0] e2_rob;
    wire [31:0]  e1_addr = e1_a + e1_imm;

    // store-to-load forwarding: youngest executed store to the same word
    reg          e1_match;
    reg [31:0]   e1_fdata;
    reg [LW-1:0] sq_age, fwd_age;
    always @(*) begin
        e1_match = 1'b0; e1_fdata = 32'd0; fwd_age = 0;
        for (i = 0; i < SQ_SZ; i = i + 1) begin
            sq_age = i - sq_head;
            if (e1_v && e1_ld && sq_av[i] && sq_addr[i][31:2] == e1_addr[31:2] &&
                (!e1_match || sq_age > fwd_age)) begin
                e1_match = 1'b1; e1_fdata = sq_data[i]; fwd_age = sq_age;
            end
        end
    end

    // dmem (M1, single address port): committing store or E1 load
    wire        c_store;
    wire        dmem_we;
    wire [31:0] dmem_addr, dmem_rdata;
    assign dmem_we   = c_store;
    assign dmem_addr = c_store ? sq_addr[sq_head] : e1_addr;
    dmem #(.WORDS(DMEM_WORDS)) u_dmem (.clk(clk), .we(dmem_we), .addr(dmem_addr),
                                      .wdata(sq_data[sq_head]), .rdata(dmem_rdata));
    wire [31:0] e1_ldata = e1_match ? e1_fdata : dmem_rdata;

    // ======================================================================
    // FPU
    // ======================================================================
    wire              fp_out_v, fp_wake_v;
    wire [31:0]       fp_out_res;
    wire [PW+RW-1:0]  fp_out_tag, fp_wake_tag;
    reg               fsel_v;
    integer           fsel_i;
    reg  [31:0]       fsel_a, fsel_b;
    fp_pipe_m3 #(.LAT(FP_LAT), .TAGW(PW + RW)) u_fpu (
        .clk(clk), .rst(rst), .flush(flush),
        .in_valid(fsel_v && !halted), .in_fp_op(fq_op[fsel_i]), .in_a(fsel_a), .in_b(fsel_b),
        .in_tag({fq_pd[fsel_i], fq_rob[fsel_i]}),
        .wake_valid(fp_wake_v), .wake_tag(fp_wake_tag),
        .out_valid(fp_out_v), .out_res(fp_out_res), .out_tag(fp_out_tag));

    // ======================================================================
    // Result buses (write-back): 0..3 ALUs, 4 FPU, 5 LSU
    // ======================================================================
    reg          bus_v   [0:NBUS-1];
    reg [PW-1:0] bus_pd  [0:NBUS-1];
    reg [31:0]   bus_val [0:NBUS-1];
    always @(*) begin
        for (k = 0; k < 4; k = k + 1) begin
            bus_v[k]   = (k < NUM_INT_ALUS) && ax_v[k] && ax_hasd[k];
            bus_pd[k]  = ax_pd[k];
            bus_val[k] = alu_res[k];
        end
        bus_v[4] = fp_out_v;  bus_pd[4] = fp_out_tag[PW+RW-1:RW];  bus_val[4] = fp_out_res;
        if (LD_LAT == 1) begin
            bus_v[5] = e1_v && e1_ld && e1_hasd; bus_pd[5] = e1_pd; bus_val[5] = e1_ldata;
        end else begin
            bus_v[5] = e2_v && e2_hasd;          bus_pd[5] = e2_pd; bus_val[5] = e2_data;
        end
    end

    // ======================================================================
    // Select: oldest-ready-first (age = ROB distance from the head)
    // ======================================================================
    reg          asel_v [0:3];
    integer      asel_i [0:3];
    reg [31:0]   asel_a [0:3], asel_b [0:3];
    reg          lsel_v;
    reg [31:0]   lsel_a, lsel_b;
    reg          taken_e [0:IQ_SZ-1];
    integer      best;
    reg [RW-1:0] age_best, age_e;
    always @(*) begin
        for (j = 0; j < IQ_SZ; j = j + 1) taken_e[j] = 1'b0;
        for (k = 0; k < 4; k = k + 1) begin
            asel_v[k] = 1'b0; asel_i[k] = 0;
            if (k < NUM_INT_ALUS) begin
                best = -1; age_best = 0;
                for (j = 0; j < IQ_SZ; j = j + 1) begin
                    age_e = iq_rob[j] - rob_head;
                    if (iq_v[j] && iq_r1[j] && iq_r2[j] && !taken_e[j] && (best < 0 || age_e < age_best)) begin
                        best = j; age_best = age_e;
                    end
                end
                if (best >= 0) begin asel_v[k] = 1'b1; asel_i[k] = best; taken_e[best] = 1'b1; end
            end
        end
        fsel_v = 1'b0; fsel_i = 0; age_best = 0;
        for (j = 0; j < FQ_SZ; j = j + 1) begin
            age_e = fq_rob[j] - rob_head;
            if (fq_v[j] && fq_r1[j] && fq_r2[j] && (!fsel_v || age_e < age_best)) begin
                fsel_v = 1'b1; fsel_i = j; age_best = age_e;
            end
        end
        lsel_v = (lq_cnt != 0) && lq_r1[lq_head] && lq_r2[lq_head];

        // operand read: physical register file, overridden by a matching result bus
        for (k = 0; k < 4; k = k + 1) begin
            asel_a[k] = prf[iq_s1[asel_i[k]]];
            asel_b[k] = prf[iq_s2[asel_i[k]]];
            for (b = 0; b < NBUS; b = b + 1) if (bus_v[b]) begin
                if (bus_pd[b] == iq_s1[asel_i[k]]) asel_a[k] = bus_val[b];
                if (bus_pd[b] == iq_s2[asel_i[k]]) asel_b[k] = bus_val[b];
            end
        end
        fsel_a = prf[fq_s1[fsel_i]];  fsel_b = prf[fq_s2[fsel_i]];
        lsel_a = prf[lq_s1[lq_head]]; lsel_b = prf[lq_s2[lq_head]];
        for (b = 0; b < NBUS; b = b + 1) if (bus_v[b]) begin
            if (bus_pd[b] == fq_s1[fsel_i])  fsel_a = bus_val[b];
            if (bus_pd[b] == fq_s2[fsel_i])  fsel_b = bus_val[b];
            if (bus_pd[b] == lq_s1[lq_head]) lsel_a = bus_val[b];
            if (bus_pd[b] == lq_s2[lq_head]) lsel_b = bus_val[b];
        end
    end

    // ======================================================================
    // Wakeup tags: broadcast in cycle t  =>  value on a result bus in t+1
    // ======================================================================
    reg          wk_v  [0:NBUS-1];
    reg [PW-1:0] wk_pd [0:NBUS-1];
    always @(*) begin
        for (k = 0; k < 4; k = k + 1) begin
            wk_v[k]  = asel_v[k] && iq_hasd[asel_i[k]];
            wk_pd[k] = iq_pd[asel_i[k]];
        end
        wk_v[4] = fp_wake_v; wk_pd[4] = fp_wake_tag[PW+RW-1:RW];
        if (LD_LAT == 1) begin
            wk_v[5] = lsel_v && lq_ld[lq_head] && lq_hasd[lq_head]; wk_pd[5] = lq_pd[lq_head];
        end else begin
            wk_v[5] = e1_v && e1_ld && e1_hasd;                    wk_pd[5] = e1_pd;
        end
    end

    // ======================================================================
    // Commit (up to 2 per cycle, strictly in program order)
    // ======================================================================
    wire [RW-1:0] rh1 = rob_head + 1'b1;
    wire ld_in_e1 = e1_v && e1_ld;                 // dmem port taken by a load
    wire c0 = !halted && rob_cnt != 0 && rob_done[rob_head] && !(rob_st[rob_head] && ld_in_e1);
    // second commit: not behind a mispredict/HALT, at most one store per cycle
    // (one dmem write port), and not a store while a load uses the dmem port
    wire c1 = c0 && rob_cnt > 1 && rob_done[rh1] &&
              !rob_mp[rob_head] && !rob_halt[rob_head] && !rob_mp[rh1] && !rob_halt[rh1] &&
              !(rob_st[rob_head] && rob_st[rh1]) && !(rob_st[rh1] && ld_in_e1);
    wire c_flush = c0 && rob_mp[rob_head];
    wire c_halt  = c0 && rob_halt[rob_head];
    assign c_store = (c0 && rob_st[rob_head]) || (c1 && rob_st[rh1]);

    // early fetch redirect on an executed misprediction
    reg          er_pend;
    reg [RW-1:0] er_rob;
    reg          xm_v;
    reg [RW-1:0] xm_rob, xm_age, x_age;
    reg [31:0]   xm_pc;
    always @(*) begin
        xm_v = 1'b0; xm_rob = 0; xm_pc = 32'd0; xm_age = 0;
        for (k = 0; k < 4; k = k + 1) begin
            x_age = ax_rob[k] - rob_head;
            if (k < NUM_INT_ALUS && ax_v[k] && ax_bt[k] != `BR_NONE && (ax_tk[k] != ax_pt[k]) &&
                (!xm_v || x_age < xm_age)) begin
                xm_v = 1'b1; xm_rob = ax_rob[k]; xm_pc = ax_npc[k]; xm_age = x_age;
            end
        end
    end
    wire er_take = xm_v && !c_flush && (!er_pend || xm_age < (er_rob - rob_head));
    always @(*) begin
        flush = c_flush;
        if (er_take) begin
            fe_redirect = 1'b1; fe_pc = xm_pc;
        end else begin
            fe_redirect = c_flush && !(er_pend && er_rob == rob_head);
            fe_pc       = rob_npc[rob_head];
        end
    end

    // ======================================================================
    // Dispatch: rename + allocation (up to 2 per cycle, in order)
    // ======================================================================
    reg     halt_block;                // HALT dispatched: stop until commit or flush
    reg     recovering;                // front end refilling after a redirect
    integer iqf0, iqf1, fqf0, fqf1, pf0, pf1;
    reg [1:0] iq_free, fq_free, pr_free;
    always @(*) begin
        iqf0 = 0; iqf1 = 0; iq_free = 0;
        for (j = IQ_SZ - 1; j >= 0; j = j - 1) if (!iq_v[j]) begin iqf1 = iqf0; iqf0 = j; end
        for (j = 0; j < IQ_SZ; j = j + 1) if (!iq_v[j] && iq_free != 2'd2) iq_free = iq_free + 1'b1;
        fqf0 = 0; fqf1 = 0; fq_free = 0;
        for (j = FQ_SZ - 1; j >= 0; j = j - 1) if (!fq_v[j]) begin fqf1 = fqf0; fqf0 = j; end
        for (j = 0; j < FQ_SZ; j = j + 1) if (!fq_v[j] && fq_free != 2'd2) fq_free = fq_free + 1'b1;
        pf0 = 0; pf1 = 0; pr_free = 0;
        for (j = NPHYS - 1; j >= 1; j = j - 1) if (!spec_used[j]) begin pf1 = pf0; pf0 = j; end
        for (j = 1; j < NPHYS; j = j + 1) if (!spec_used[j] && pr_free != 2'd2) pr_free = pr_free + 1'b1;
    end

    wire [RW+1:0] rob_room = ROB_SIZE - rob_cnt;
    wire [LW+1:0] lq_room  = LQ_SZ - lq_cnt;
    wire [LW+1:0] sq_room  = SQ_SZ - sq_cnt;
    wire front_ok = !halt_block && !flush && !halted && !er_pend;
    wire ok0 = h0_v && front_ok && rob_room >= 1 &&
               (fu0 != FU_ALU || iq_free >= 1) && (fu0 != FU_FPU || fq_free >= 1) &&
               (fu0 != FU_LSU || lq_room >= 1) && (!st0 || sq_room >= 1) && (!de0 || pr_free >= 1);
    wire [1:0] n_iq = (fu0 == FU_ALU) + (fu1 == FU_ALU);
    wire [1:0] n_fq = (fu0 == FU_FPU) + (fu1 == FU_FPU);
    wire [1:0] n_lq = (fu0 == FU_LSU) + (fu1 == FU_LSU);
    wire [1:0] n_sq = st0 + st1;
    wire [1:0] n_pr = de0 + de1;
    wire ok1 = ok0 && h1_v && !d0_halt && rob_room >= 2 &&
               (fu1 != FU_ALU || iq_free >= n_iq) && (fu1 != FU_FPU || fq_free >= n_fq) &&
               (fu1 != FU_LSU || lq_room >= n_lq) && (!st1 || sq_room >= n_sq) && (!de1 || pr_free >= n_pr);
    assign n_disp = ok0 ? (ok1 ? 2'd2 : 2'd1) : 2'd0;

    // ---- register renaming of the two instructions ----
    wire [PW-1:0] np0 = pf0[PW-1:0];
    wire [PW-1:0] np1 = de0 ? pf1[PW-1:0] : pf0[PW-1:0];
    reg  [PW-1:0] t1_0, t2_0, t1_1, t2_1, od0, od1;
    reg           r1_0, r2_0, r1_1, r2_1;
    always @(*) begin
        t1_0 = d0_u1 ? rat[d0_s1id] : {PW{1'b0}};       // R0 / unused source -> P0
        t2_0 = d0_u2 ? rat[d0_s2id] : {PW{1'b0}};
        od0  = rat[d0_rdid];
        // intra-group RAW: slot 1 reads slot 0's new physical register
        t1_1 = !d1_u1 ? {PW{1'b0}} : (de0 && d1_s1id == d0_rdid) ? np0 : rat[d1_s1id];
        t2_1 = !d1_u2 ? {PW{1'b0}} : (de0 && d1_s2id == d0_rdid) ? np0 : rat[d1_s2id];
        // intra-group WAW: slot 1's previous mapping is slot 0's new register
        od1  = (de0 && d1_rdid == d0_rdid) ? np0 : rat[d1_rdid];
        r1_0 = pready[t1_0]; r2_0 = pready[t2_0];
        r1_1 = pready[t1_1]; r2_1 = pready[t2_1];
        for (k = 0; k < NBUS; k = k + 1) if (wk_v[k]) begin
            if (wk_pd[k] == t1_0) r1_0 = 1'b1;
            if (wk_pd[k] == t2_0) r2_0 = 1'b1;
            if (wk_pd[k] == t1_1) r1_1 = 1'b1;
            if (wk_pd[k] == t2_1) r2_1 = 1'b1;
        end
        if (de0 && d1_u1 && d1_s1id == d0_rdid) r1_1 = 1'b0;
        if (de0 && d1_u2 && d1_s2id == d0_rdid) r2_1 = 1'b0;
    end

    wire [RW-1:0] rt1 = rob_tail + 1'b1;
    integer iq_slot1, fq_slot1;
    always @(*) begin
        iq_slot1 = (fu0 == FU_ALU) ? iqf1 : iqf0;
        fq_slot1 = (fu0 == FU_FPU) ? fqf1 : fqf0;
    end
    wire [LW-1:0] lq_slot1 = lq_tail + (fu0 == FU_LSU);
    wire [LW-1:0] sq_slot1 = sq_tail + st0;

    // ======================================================================
    // Performance counters
    // ======================================================================
    reg [31:0] pc_dual_commit, pc_lost_rob, pc_lost_rs, pc_lost_ctrl, pc_lost_fetch;
    reg [31:0] pc_branches, pc_mispred, pc_alu [0:3], pc_fpu, pc_lsu, pc_stlf, pc_renamed;
    reg [31:0] pc_war_removed, pc_waw_removed;
    // classification of the dispatch slots lost this cycle
    reg [1:0]  lost_n;
    reg [2:0]  lost_why;          // 0 none 1 rob full 2 rs/lsq full 3 control 4 fetch empty
    always @(*) begin
        // In Policy C a data dependence never stalls dispatch: dependent
        // instructions wait in the window, so data hazards show up as
        // "window full" (ROB or reservation stations / LSQ).
        lost_n = 2'd0; lost_why = 3'd0;
        if (!halted && !halt_block) begin
            lost_n = 2'd2 - n_disp;
            if (lost_n != 0) begin
                if (flush || er_pend)                            lost_why = 3'd3;
                else if (n_disp == 0 ? !h0_v : !h1_v)            lost_why = recovering ? 3'd3 : 3'd4;
                else if (n_disp == 0 ? rob_room < 1 : rob_room < 2) lost_why = 3'd1;
                else if (n_disp == 1 && d0_halt)                 lost_why = 3'd0;
                else                                             lost_why = 3'd2;
            end
        end
    end
    // Partial count of false dependences removed by renaming, seen at dispatch:
    //   war_n: slot 1 writes a register that slot 0 (same dispatch pair) reads
    //   waw_n: same destination inside the pair, or the destination's current
    //          mapping is still being computed by an older in-flight instruction
    // (WAR/WAW with instructions dispatched in earlier cycles that have already
    //  read/produced their values are not counted; use the trace for evidence.)
    reg [1:0] war_n, waw_n;
    always @(*) begin
        war_n = 0; waw_n = 0;
        if (ok1 && de1) begin
            if ((d0_u1 && d0_s1id == d1_rdid) || (d0_u2 && d0_s2id == d1_rdid)) war_n = war_n + 1'b1;
            if (de0 && d0_rdid == d1_rdid) waw_n = waw_n + 1'b1;
        end
        // destination still pending from an older in-flight instruction (WAW with the window)
        if (ok0 && de0 && !pready[rat[d0_rdid]]) waw_n = waw_n + 1'b1;
        if (ok1 && de1 && !(de0 && d1_rdid == d0_rdid) && !pready[rat[d1_rdid]]) waw_n = waw_n + 1'b1;
    end

    task dump_perf(input integer f);
        begin
            $fdisplay(f, "P dual_commit %0d\nP lost_rob %0d\nP lost_rs %0d",
                      pc_dual_commit, pc_lost_rob, pc_lost_rs);
            $fdisplay(f, "P lost_ctrl %0d\nP lost_fetch %0d\nP branches %0d\nP mispredicts %0d",
                      pc_lost_ctrl, pc_lost_fetch, pc_branches, pc_mispred);
            $fdisplay(f, "P alu0 %0d\nP alu1 %0d\nP alu2 %0d\nP alu3 %0d\nP fpu %0d\nP lsu %0d",
                      pc_alu[0], pc_alu[1], pc_alu[2], pc_alu[3], pc_fpu, pc_lsu);
            $fdisplay(f, "P stlf %0d\nP renamed %0d\nP war_removed %0d\nP waw_removed %0d",
                      pc_stlf, pc_renamed, pc_war_removed, pc_waw_removed);
        end
    endtask

    // ---- cycle trace: dispatch (DS), issue (IS), write-back (WB), commit (CM) ----
    task trace_cycle(input integer f);
        begin
            // DS line: cycle DS seq pc rob# [arch->new phys (old phys)]
            if (ok0) begin
                if (de0) $fdisplay(f, "%0d DS %0d %0d rob%0d %0s%0d->P%0d(old_P%0d)", cycle_count, h0_seq, h0_pc >> 2,
                                   rob_tail, d0_rdid[4] ? "F" : "R", d0_rdid[3:0], np0, od0);
                else     $fdisplay(f, "%0d DS %0d %0d rob%0d -", cycle_count, h0_seq, h0_pc >> 2, rob_tail);
            end
            if (ok1) begin
                if (de1) $fdisplay(f, "%0d DS %0d %0d rob%0d %0s%0d->P%0d(old_P%0d)", cycle_count, h1_seq, h1_pc >> 2,
                                   rt1, d1_rdid[4] ? "F" : "R", d1_rdid[3:0], np1, od1);
                else     $fdisplay(f, "%0d DS %0d %0d rob%0d -", cycle_count, h1_seq, h1_pc >> 2, rt1);
            end
            for (k = 0; k < NUM_INT_ALUS; k = k + 1) if (asel_v[k])
                $fdisplay(f, "%0d IS %0d %0d ALU%0d", cycle_count, rob_seq[iq_rob[asel_i[k]]],
                          rob_pc[iq_rob[asel_i[k]]] >> 2, k);
            if (fsel_v) $fdisplay(f, "%0d IS %0d %0d FPU", cycle_count, rob_seq[fq_rob[fsel_i]], rob_pc[fq_rob[fsel_i]] >> 2);
            if (lsel_v) $fdisplay(f, "%0d IS %0d %0d LSU", cycle_count, rob_seq[lq_rob[lq_head]], rob_pc[lq_rob[lq_head]] >> 2);
            for (k = 0; k < NUM_INT_ALUS; k = k + 1) if (ax_v[k])
                $fdisplay(f, "%0d WB %0d %0d", cycle_count, rob_seq[ax_rob[k]], rob_pc[ax_rob[k]] >> 2);
            if (fp_out_v) $fdisplay(f, "%0d WB %0d %0d", cycle_count, rob_seq[fp_out_tag[RW-1:0]], rob_pc[fp_out_tag[RW-1:0]] >> 2);
            if (LD_LAT == 1 ? (e1_v && e1_ld) : e2_v)
                $fdisplay(f, "%0d WB %0d %0d", cycle_count, rob_seq[LD_LAT == 1 ? e1_rob : e2_rob],
                          rob_pc[LD_LAT == 1 ? e1_rob : e2_rob] >> 2);
            if (e1_v && e1_st) $fdisplay(f, "%0d WB %0d %0d", cycle_count, rob_seq[e1_rob], rob_pc[e1_rob] >> 2);
            if (c0) $fdisplay(f, "%0d CM %0d %0d", cycle_count, rob_seq[rob_head], rob_pc[rob_head] >> 2);
            if (c1) $fdisplay(f, "%0d CM %0d %0d", cycle_count, rob_seq[rh1], rob_pc[rh1] >> 2);
            if (er_take) $fdisplay(f, "%0d REDIRECT %0d", cycle_count, xm_pc >> 2);
            if (c_flush) $fdisplay(f, "%0d FLUSH %0d", cycle_count, rob_npc[rob_head] >> 2);
        end
    endtask

    // ======================================================================
    // Sequential logic
    // ======================================================================
    always @(posedge clk) begin
        if (rst) begin
            halted <= 1'b0; halt_block <= 1'b0; recovering <= 1'b0; er_pend <= 1'b0; er_rob <= 0;
            cycle_count <= 32'd0; instr_committed <= 32'd0;
            pc_dual_commit <= 0; pc_lost_rob <= 0; pc_lost_rs <= 0;
            pc_lost_ctrl <= 0; pc_lost_fetch <= 0; pc_branches <= 0; pc_mispred <= 0;
            pc_fpu <= 0; pc_lsu <= 0; pc_stlf <= 0; pc_renamed <= 0; pc_war_removed <= 0; pc_waw_removed <= 0;
            for (k = 0; k < 4; k = k + 1) begin pc_alu[k] <= 0; ax_v[k] <= 1'b0; end
            for (i = 0; i < 32; i = i + 1) begin rat[i] <= i; crat[i] <= i; end
            for (i = 0; i < NPHYS; i = i + 1) begin
                spec_used[i] <= (i < 32); commit_used[i] <= (i < 32);
                pready[i] <= 1'b1; prf[i] <= 32'd0;
            end
            for (i = 0; i < ROB_SIZE; i = i + 1) begin
                rob_done[i] <= 1'b0; rob_st[i] <= 1'b0; rob_mp[i] <= 1'b0; rob_halt[i] <= 1'b0;
            end
            rob_head <= 0; rob_tail <= 0; rob_cnt <= 0;
            for (i = 0; i < IQ_SZ; i = i + 1) iq_v[i] <= 1'b0;
            for (i = 0; i < FQ_SZ; i = i + 1) fq_v[i] <= 1'b0;
            for (i = 0; i < LQ_SZ; i = i + 1) begin lq_r1[i] <= 1'b0; lq_r2[i] <= 1'b0; end
            lq_head <= 0; lq_tail <= 0; lq_cnt <= 0;
            sq_head <= 0; sq_tail <= 0; sq_cnt <= 0;
            for (i = 0; i < SQ_SZ; i = i + 1) sq_av[i] <= 1'b0;
            e1_v <= 1'b0; e2_v <= 1'b0;
        end else if (!halted) begin
            // ---------------- performance counters ----------------
            cycle_count     <= cycle_count + 32'd1;
            instr_committed <= instr_committed + (c0 && !c_halt) + c1;
            if (c1) pc_dual_commit <= pc_dual_commit + 1;
            case (lost_why)
                3'd1: pc_lost_rob   <= pc_lost_rob + lost_n;
                3'd2: pc_lost_rs    <= pc_lost_rs + lost_n;
                3'd3: pc_lost_ctrl  <= pc_lost_ctrl + lost_n;
                3'd4: pc_lost_fetch <= pc_lost_fetch + lost_n;
                default: ;
            endcase
            pc_branches <= pc_branches + (c0 && rob_br[rob_head]) + (c1 && rob_br[rh1]);
            if (c_flush) pc_mispred <= pc_mispred + 1;
            for (k = 0; k < 4; k = k + 1) if (asel_v[k]) pc_alu[k] <= pc_alu[k] + 1;
            if (fsel_v) pc_fpu <= pc_fpu + 1;
            if (lsel_v) pc_lsu <= pc_lsu + 1;
            if (e1_v && e1_ld && e1_match) pc_stlf <= pc_stlf + 1;
            pc_renamed     <= pc_renamed + (ok0 && de0) + (ok1 && de1);
            pc_war_removed <= pc_war_removed + war_n;
            pc_waw_removed <= pc_waw_removed + waw_n;

            // ---------------- write-back ----------------
            for (b = 0; b < NBUS; b = b + 1)
                if (bus_v[b]) prf[bus_pd[b]] <= bus_val[b];
            for (k = 0; k < NUM_INT_ALUS; k = k + 1)
                if (ax_v[k]) begin
                    rob_done[ax_rob[k]] <= 1'b1;
                    if (ax_bt[k] != `BR_NONE) begin
                        rob_mp[ax_rob[k]]  <= (ax_tk[k] != ax_pt[k]);
                        rob_npc[ax_rob[k]] <= ax_npc[k];
                    end
                end
            if (fp_out_v) rob_done[fp_out_tag[RW-1:0]] <= 1'b1;

            // ---------------- wakeup ----------------
            for (k = 0; k < NBUS; k = k + 1) if (wk_v[k]) begin
                pready[wk_pd[k]] <= 1'b1;
                for (j = 0; j < IQ_SZ; j = j + 1) begin
                    if (iq_s1[j] == wk_pd[k]) iq_r1[j] <= 1'b1;
                    if (iq_s2[j] == wk_pd[k]) iq_r2[j] <= 1'b1;
                end
                for (j = 0; j < FQ_SZ; j = j + 1) begin
                    if (fq_s1[j] == wk_pd[k]) fq_r1[j] <= 1'b1;
                    if (fq_s2[j] == wk_pd[k]) fq_r2[j] <= 1'b1;
                end
                for (j = 0; j < LQ_SZ; j = j + 1) begin
                    if (lq_s1[j] == wk_pd[k]) lq_r1[j] <= 1'b1;
                    if (lq_s2[j] == wk_pd[k]) lq_r2[j] <= 1'b1;
                end
            end

            // ---------------- issue to the integer ALUs and the FPU ----------------
            for (k = 0; k < 4; k = k + 1) begin
                ax_v[k] <= asel_v[k];
                if (asel_v[k]) begin
                    iq_v[asel_i[k]] <= 1'b0;
                    ax_aop[k] <= iq_aop[asel_i[k]]; ax_bt[k]  <= iq_bt[asel_i[k]];
                    ax_si[k]  <= iq_si[asel_i[k]];  ax_ss[k]  <= iq_ss[asel_i[k]];
                    ax_sh[k]  <= iq_sh[asel_i[k]];  ax_imm[k] <= iq_imm[asel_i[k]];
                    ax_pc[k]  <= iq_pc[asel_i[k]];  ax_pt[k]  <= iq_pt[asel_i[k]];
                    ax_hasd[k] <= iq_hasd[asel_i[k]]; ax_pd[k] <= iq_pd[asel_i[k]];
                    ax_rob[k] <= iq_rob[asel_i[k]];
                    ax_a[k]   <= asel_a[k];         ax_b[k]   <= asel_b[k];
                end
            end
            if (fsel_v) fq_v[fsel_i] <= 1'b0;

            // ---------------- LSU pipeline ----------------
            e2_v <= e1_v && e1_ld;
            e2_hasd <= e1_hasd; e2_pd <= e1_pd; e2_rob <= e1_rob; e2_data <= e1_ldata;
            if (e1_v && e1_ld && LD_LAT == 1) rob_done[e1_rob] <= 1'b1;
            if (e2_v && LD_LAT != 1)          rob_done[e2_rob] <= 1'b1;
            if (e1_v && e1_st) begin
                sq_av[e1_sqi] <= 1'b1; sq_addr[e1_sqi] <= e1_addr; sq_data[e1_sqi] <= e1_b;
                rob_done[e1_rob] <= 1'b1;
            end
            e1_v <= lsel_v;
            if (lsel_v) begin
                e1_ld <= lq_ld[lq_head]; e1_st <= lq_st[lq_head]; e1_hasd <= lq_hasd[lq_head];
                e1_a  <= lsel_a; e1_b <= lsel_b; e1_imm <= lq_imm[lq_head];
                e1_pd <= lq_pd[lq_head]; e1_rob <= lq_rob[lq_head]; e1_sqi <= lq_sqi[lq_head];
            end

            // ---------------- dispatch ----------------
            if (ok0) begin
                rob_done[rob_tail] <= (fu0 == FU_NONE);
                rob_hasd[rob_tail] <= de0;   rob_ad[rob_tail] <= d0_rdid;
                rob_pd[rob_tail]   <= np0;   rob_od[rob_tail] <= od0;
                rob_st[rob_tail]   <= st0;   rob_br[rob_tail] <= br0;
                rob_mp[rob_tail]   <= 1'b0;  rob_halt[rob_tail] <= d0_halt;
                rob_pc[rob_tail]   <= h0_pc; rob_seq[rob_tail] <= h0_seq;
                if (de0) begin rat[d0_rdid] <= np0; spec_used[np0] <= 1'b1; pready[np0] <= 1'b0; end
                case (fu0)
                    FU_ALU: begin
                        iq_v[iqf0] <= 1'b1; iq_aop[iqf0] <= d0_aop; iq_bt[iqf0] <= br0 ? d0_bt : `BR_NONE;
                        iq_si[iqf0] <= d0_si; iq_ss[iqf0] <= d0_ss; iq_sh[iqf0] <= d0_sh;
                        iq_imm[iqf0] <= d0_imm; iq_pc[iqf0] <= h0_pc; iq_pt[iqf0] <= h0_pt;
                        iq_hasd[iqf0] <= de0; iq_pd[iqf0] <= np0; iq_rob[iqf0] <= rob_tail;
                        iq_s1[iqf0] <= t1_0; iq_s2[iqf0] <= t2_0; iq_r1[iqf0] <= r1_0; iq_r2[iqf0] <= r2_0;
                    end
                    FU_FPU: begin
                        fq_v[fqf0] <= 1'b1; fq_op[fqf0] <= d0_fop; fq_pd[fqf0] <= np0; fq_rob[fqf0] <= rob_tail;
                        fq_s1[fqf0] <= t1_0; fq_s2[fqf0] <= t2_0; fq_r1[fqf0] <= r1_0; fq_r2[fqf0] <= r2_0;
                    end
                    FU_LSU: begin
                        lq_ld[lq_tail] <= d0_mr; lq_st[lq_tail] <= d0_mw; lq_hasd[lq_tail] <= de0;
                        lq_imm[lq_tail] <= d0_imm; lq_pd[lq_tail] <= np0; lq_rob[lq_tail] <= rob_tail;
                        lq_sqi[lq_tail] <= sq_tail;
                        lq_s1[lq_tail] <= t1_0; lq_s2[lq_tail] <= t2_0; lq_r1[lq_tail] <= r1_0; lq_r2[lq_tail] <= r2_0;
                    end
                    default: ;
                endcase
            end
            if (ok1) begin
                rob_done[rt1] <= (fu1 == FU_NONE);
                rob_hasd[rt1] <= de1;   rob_ad[rt1] <= d1_rdid;
                rob_pd[rt1]   <= np1;   rob_od[rt1] <= od1;
                rob_st[rt1]   <= st1;   rob_br[rt1] <= br1;
                rob_mp[rt1]   <= 1'b0;  rob_halt[rt1] <= d1_halt;
                rob_pc[rt1]   <= h1_pc; rob_seq[rt1] <= h1_seq;
                if (de1) begin rat[d1_rdid] <= np1; spec_used[np1] <= 1'b1; pready[np1] <= 1'b0; end
                case (fu1)
                    FU_ALU: begin
                        iq_v[iq_slot1] <= 1'b1; iq_aop[iq_slot1] <= d1_aop; iq_bt[iq_slot1] <= br1 ? d1_bt : `BR_NONE;
                        iq_si[iq_slot1] <= d1_si; iq_ss[iq_slot1] <= d1_ss; iq_sh[iq_slot1] <= d1_sh;
                        iq_imm[iq_slot1] <= d1_imm; iq_pc[iq_slot1] <= h1_pc; iq_pt[iq_slot1] <= h1_pt;
                        iq_hasd[iq_slot1] <= de1; iq_pd[iq_slot1] <= np1; iq_rob[iq_slot1] <= rt1;
                        iq_s1[iq_slot1] <= t1_1; iq_s2[iq_slot1] <= t2_1;
                        iq_r1[iq_slot1] <= r1_1; iq_r2[iq_slot1] <= r2_1;
                    end
                    FU_FPU: begin
                        fq_v[fq_slot1] <= 1'b1; fq_op[fq_slot1] <= d1_fop; fq_pd[fq_slot1] <= np1;
                        fq_rob[fq_slot1] <= rt1;
                        fq_s1[fq_slot1] <= t1_1; fq_s2[fq_slot1] <= t2_1;
                        fq_r1[fq_slot1] <= r1_1; fq_r2[fq_slot1] <= r2_1;
                    end
                    FU_LSU: begin
                        lq_ld[lq_slot1] <= d1_mr; lq_st[lq_slot1] <= d1_mw; lq_hasd[lq_slot1] <= de1;
                        lq_imm[lq_slot1] <= d1_imm; lq_pd[lq_slot1] <= np1; lq_rob[lq_slot1] <= rt1;
                        lq_sqi[lq_slot1] <= sq_slot1;
                        lq_s1[lq_slot1] <= t1_1; lq_s2[lq_slot1] <= t2_1;
                        lq_r1[lq_slot1] <= r1_1; lq_r2[lq_slot1] <= r2_1;
                    end
                    default: ;
                endcase
            end
            if ((ok0 && d0_halt) || (ok1 && d1_halt)) halt_block <= 1'b1;
            if (n_disp != 0) recovering <= 1'b0;
            if (er_take) recovering <= 1'b1;

            // pointers and counters
            rob_tail <= rob_tail + n_disp;
            rob_head <= rob_head + c0 + c1;
            rob_cnt  <= rob_cnt + n_disp - c0 - c1;
            lq_tail  <= lq_tail + (ok0 && fu0 == FU_LSU) + (ok1 && fu1 == FU_LSU);
            lq_head  <= lq_head + lsel_v;
            lq_cnt   <= lq_cnt + (ok0 && fu0 == FU_LSU) + (ok1 && fu1 == FU_LSU) - lsel_v;
            sq_tail  <= sq_tail + (ok0 && st0) + (ok1 && st1);
            sq_head  <= sq_head + c_store;
            sq_cnt   <= sq_cnt + (ok0 && st0) + (ok1 && st1) - c_store;
            if (c_store) sq_av[sq_head] <= 1'b0;

            // ---------------- commit: committed map, free the old register ----------------
            if (c0 && rob_hasd[rob_head]) begin
                crat[rob_ad[rob_head]]        <= rob_pd[rob_head];
                commit_used[rob_pd[rob_head]] <= 1'b1;
                commit_used[rob_od[rob_head]] <= 1'b0;
                spec_used[rob_od[rob_head]]   <= 1'b0;
            end
            if (c1 && rob_hasd[rh1]) begin
                crat[rob_ad[rh1]]        <= rob_pd[rh1];
                commit_used[rob_pd[rh1]] <= 1'b1;
                commit_used[rob_od[rh1]] <= 1'b0;
                spec_used[rob_od[rh1]]   <= 1'b0;
            end
            if (c_halt) halted <= 1'b1;

            // ---------------- misprediction recovery (overrides the above) ----------------
            if (er_take) begin er_pend <= 1'b1; er_rob <= xm_rob; end
            if (flush) begin
                recovering <= 1'b1; halt_block <= 1'b0; er_pend <= 1'b0;
                for (i = 0; i < 32; i = i + 1) rat[i] <= crat[i];
                for (i = 0; i < NPHYS; i = i + 1) begin
                    spec_used[i] <= commit_used[i];
                    pready[i]    <= 1'b1;
                end
                rob_head <= 0; rob_tail <= 0; rob_cnt <= 0;
                for (i = 0; i < IQ_SZ; i = i + 1) iq_v[i] <= 1'b0;
                for (i = 0; i < FQ_SZ; i = i + 1) fq_v[i] <= 1'b0;
                lq_head <= 0; lq_tail <= 0; lq_cnt <= 0;
                sq_head <= 0; sq_tail <= 0; sq_cnt <= 0;
                for (i = 0; i < SQ_SZ; i = i + 1) sq_av[i] <= 1'b0;
                for (k = 0; k < 4; k = k + 1) ax_v[k] <= 1'b0;
                e1_v <= 1'b0; e2_v <= 1'b0;
            end
        end
    end
endmodule
