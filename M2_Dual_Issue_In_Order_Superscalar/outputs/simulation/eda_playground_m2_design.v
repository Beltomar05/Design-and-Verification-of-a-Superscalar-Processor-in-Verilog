// ============================================================================
// EDA PLAYGROUND DESIGN BUNDLE -- Milestone 2 Dual-Issue (Policies A & B)
// Paste into design.sv (Icarus Verilog 12.0, -Wall -g2012, Open EPWave)
// Reuses M1 decoder, alu_int, alu_fp, dmem unchanged.
// ============================================================================
// ============================================================================
// ece447_defs.vh -- Shared ECE447-RISC32 ISA & Pipeline Control Definitions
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



// --- M1 reused: decoder.v ---
// ============================================================================
// decoder.v -- Pure Combinational ECE447-RISC32 Instruction Decoder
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


// --- M1 reused: alu_int.v ---
// ============================================================================
// alu_int.v -- Pure Combinational 32-bit Integer ALU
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


// --- M1 reused: alu_fp.v ---
// ============================================================================
// alu_fp.v -- Simplified IEEE-754 Binary32 FP ALU (Synthesizable Verilog-2001)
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


// --- M1 reused: dmem.v ---
// ============================================================================
// dmem.v -- Behavioral Separate Data Memory (Comb Read, Sync Write)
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


// --- M2 new: imem_dual.v ---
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


// --- M2 new: regfile_int_dual.v ---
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


// --- M2 new: regfile_fp_dual.v ---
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


// --- M2 new: alu_fp_pipe.v ---
// ============================================================================
// alu_fp_pipe.v -- Pipelined FP ALU Wrapper Around Verified M1 alu_fp.v
//   UNIT_LATENCY_MODE = 0: 3-cycle pipeline (FP1 -> FP2 -> FP3, II = 1)
//   UNIT_LATENCY_MODE = 1: 1-cycle combinational pass-through (Sheet 4 Q1 mode)
// ============================================================================
module alu_fp_pipe #(
    parameter UNIT_LATENCY_MODE = 0
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        in_valid,
    input  wire [31:0] in_a,
    input  wire [31:0] in_b,
    input  wire [1:0]  in_fp_op,
    input  wire [3:0]  in_rd,
    input  wire [4:0]  in_rd_id,
    input  wire [31:0] in_pc,
    output wire        out_valid,
    output wire [31:0] out_result,
    output wire [3:0]  out_rd,
    output wire [4:0]  out_rd_id,
    output wire [31:0] out_pc,
    output wire        s1_valid,
    output wire [4:0]  s1_rd_id,
    output wire        s2_valid,
    output wire [4:0]  s2_rd_id,
    output wire        busy
);
    // Stage 1 registers (FP1 -> FP2)
    reg        r1_valid;
    reg [31:0] r1_a, r1_b, r1_pc;
    reg [1:0]  r1_fp_op;
    reg [3:0]  r1_rd;
    reg [4:0]  r1_rd_id;

    // Stage 2 registers (FP2 -> FP3)
    reg        r2_valid;
    reg [31:0] r2_result, r2_pc;
    reg [3:0]  r2_rd;
    reg [4:0]  r2_rd_id;

    wire [31:0] fp_in_a  = (UNIT_LATENCY_MODE != 0) ? in_a     : r1_a;
    wire [31:0] fp_in_b  = (UNIT_LATENCY_MODE != 0) ? in_b     : r1_b;
    wire [1:0]  fp_in_op = (UNIT_LATENCY_MODE != 0) ? in_fp_op : r1_fp_op;
    wire [31:0] fp_res;

    alu_fp u_alu_fp_core (
        .a     (fp_in_a),
        .b     (fp_in_b),
        .fp_op (fp_in_op),
        .result(fp_res)
    );

    always @(posedge clk) begin
        if (rst) begin
            r1_valid  <= 1'b0;
            r1_a      <= 32'd0;
            r1_b      <= 32'd0;
            r1_pc     <= 32'd0;
            r1_fp_op  <= 2'd0;
            r1_rd     <= 4'd0;
            r1_rd_id  <= 5'd0;
            r2_valid  <= 1'b0;
            r2_result <= 32'd0;
            r2_pc     <= 32'd0;
            r2_rd     <= 4'd0;
            r2_rd_id  <= 5'd0;
        end else if (UNIT_LATENCY_MODE == 0) begin
            r1_valid  <= in_valid;
            r1_a      <= in_a;
            r1_b      <= in_b;
            r1_pc     <= in_pc;
            r1_fp_op  <= in_fp_op;
            r1_rd     <= in_rd;
            r1_rd_id  <= in_rd_id;

            r2_valid  <= r1_valid;
            r2_result <= fp_res;
            r2_pc     <= r1_pc;
            r2_rd     <= r1_rd;
            r2_rd_id  <= r1_rd_id;
        end
    end

    assign s1_valid  = (UNIT_LATENCY_MODE != 0) ? 1'b0 : r1_valid;
    assign s1_rd_id  = (UNIT_LATENCY_MODE != 0) ? 5'd0 : r1_rd_id;
    assign s2_valid  = (UNIT_LATENCY_MODE != 0) ? 1'b0 : r2_valid;
    assign s2_rd_id  = (UNIT_LATENCY_MODE != 0) ? 5'd0 : r2_rd_id;

    assign out_valid  = (UNIT_LATENCY_MODE != 0) ? in_valid : r2_valid;
    assign out_result = (UNIT_LATENCY_MODE != 0) ? fp_res   : r2_result;
    assign out_rd     = (UNIT_LATENCY_MODE != 0) ? in_rd    : r2_rd;
    assign out_rd_id  = (UNIT_LATENCY_MODE != 0) ? in_rd_id : r2_rd_id;
    assign out_pc     = (UNIT_LATENCY_MODE != 0) ? in_pc    : r2_pc;

    assign busy = (UNIT_LATENCY_MODE != 0) ? in_valid : (r1_valid || r2_valid);
endmodule


// --- M2 new: lsu_pipe.v ---
// ============================================================================
// lsu_pipe.v -- Pipelined Load/Store Unit (Connects to External dmem u_dmem)
//   UNIT_LATENCY_MODE = 0: 2-cycle pipeline (LSU1_ADDR -> LSU2_MEM, II = 1)
//   UNIT_LATENCY_MODE = 1: 1-cycle pass-through (Sheet 4 unit-latency mode)
// ============================================================================
module lsu_pipe #(
    parameter UNIT_LATENCY_MODE = 0
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        in_valid,
    input  wire        in_mem_read,
    input  wire        in_mem_write,
    input  wire        in_reg_write,
    input  wire        in_dst_is_fp,
    input  wire [31:0] in_base,
    input  wire [31:0] in_offset,
    input  wire [31:0] in_store_data,
    input  wire [3:0]  in_rd,
    input  wire [4:0]  in_rd_id,
    input  wire [31:0] in_pc,
    output wire        dmem_we,
    output wire [31:0] dmem_addr,
    output wire [31:0] dmem_wdata,
    input  wire [31:0] dmem_rdata,
    output wire        out_valid,
    output wire        out_reg_write,
    output wire        out_dst_is_fp,
    output wire [31:0] out_rdata,
    output wire [3:0]  out_rd,
    output wire [4:0]  out_rd_id,
    output wire [31:0] out_pc,
    output wire        s1_valid,
    output wire        s1_reg_write,
    output wire [4:0]  s1_rd_id,
    output wire        busy
);
    wire [31:0] eff_addr = in_base + in_offset;

    reg        r1_valid;
    reg        r1_mem_read;
    reg        r1_mem_write;
    reg        r1_reg_write;
    reg        r1_dst_is_fp;
    reg [31:0] r1_addr;
    reg [31:0] r1_store_data;
    reg [3:0]  r1_rd;
    reg [4:0]  r1_rd_id;
    reg [31:0] r1_pc;

    always @(posedge clk) begin
        if (rst) begin
            r1_valid      <= 1'b0;
            r1_mem_read   <= 1'b0;
            r1_mem_write  <= 1'b0;
            r1_reg_write  <= 1'b0;
            r1_dst_is_fp  <= 1'b0;
            r1_addr       <= 32'd0;
            r1_store_data <= 32'd0;
            r1_rd         <= 4'd0;
            r1_rd_id      <= 5'd0;
            r1_pc         <= 32'd0;
        end else if (UNIT_LATENCY_MODE == 0) begin
            r1_valid      <= in_valid;
            r1_mem_read   <= in_mem_read;
            r1_mem_write  <= in_mem_write;
            r1_reg_write  <= in_reg_write;
            r1_dst_is_fp  <= in_dst_is_fp;
            r1_addr       <= eff_addr;
            r1_store_data <= in_store_data;
            r1_rd         <= in_rd;
            r1_rd_id      <= in_rd_id;
            r1_pc         <= in_pc;
        end
    end

    assign dmem_we    = (UNIT_LATENCY_MODE != 0) ? (in_valid && in_mem_write) : (r1_valid && r1_mem_write);
    assign dmem_addr  = (UNIT_LATENCY_MODE != 0) ? eff_addr                   : r1_addr;
    assign dmem_wdata = (UNIT_LATENCY_MODE != 0) ? in_store_data              : r1_store_data;

    assign s1_valid     = (UNIT_LATENCY_MODE != 0) ? 1'b0 : r1_valid;
    assign s1_reg_write = (UNIT_LATENCY_MODE != 0) ? 1'b0 : (r1_valid && r1_reg_write);
    assign s1_rd_id     = (UNIT_LATENCY_MODE != 0) ? 5'd0 : r1_rd_id;

    assign out_valid     = (UNIT_LATENCY_MODE != 0) ? in_valid     : r1_valid;
    assign out_reg_write = (UNIT_LATENCY_MODE != 0) ? in_reg_write : r1_reg_write;
    assign out_dst_is_fp = (UNIT_LATENCY_MODE != 0) ? in_dst_is_fp : r1_dst_is_fp;
    assign out_rdata     = dmem_rdata;
    assign out_rd        = (UNIT_LATENCY_MODE != 0) ? in_rd        : r1_rd;
    assign out_rd_id     = (UNIT_LATENCY_MODE != 0) ? in_rd_id     : r1_rd_id;
    assign out_pc        = (UNIT_LATENCY_MODE != 0) ? in_pc        : r1_pc;

    assign busy = (UNIT_LATENCY_MODE != 0) ? in_valid : r1_valid;
endmodule


// --- M2 new: pair_hazard_and_issue.v ---
// ============================================================================
// pair_hazard_and_issue.v -- M2 Dual-Issue Hazard, Resource & Policy Controller
//   POLICY = 0: Policy A -- In-order issue, IN-ORDER completion
//   POLICY = 1: Policy B -- In-order issue, OUT-OF-ORDER completion
//   UNIT_LATENCY_MODE = 0: Int=1, LSU=2, FP=3 cycles
//   UNIT_LATENCY_MODE = 1: All units 1 cycle (Sheet 4 Q1 comparison mode)
//
// FU encoding: 2'd0=ALU0 (branch-capable), 2'd1=ALU1, 2'd2=FPU, 2'd3=LSU
// ============================================================================

module pair_hazard_and_issue #(
    parameter POLICY = 0,
    parameter UNIT_LATENCY_MODE = 0
) (
    input  wire       valid0,
    input  wire       valid1,
    input  wire [4:0] i0_rs1_id,
    input  wire [4:0] i0_rs2_id,
    input  wire [4:0] i0_rd_id,
    input  wire       i0_use_rs1,
    input  wire       i0_use_rs2,
    input  wire       i0_reg_write,
    input  wire       i0_is_fp_op,
    input  wire       i0_mem_read,
    input  wire       i0_mem_write,
    input  wire [2:0] i0_branch_type,
    input  wire       i0_is_halt,
    input  wire [4:0] i1_rs1_id,
    input  wire [4:0] i1_rs2_id,
    input  wire [4:0] i1_rd_id,
    input  wire       i1_use_rs1,
    input  wire       i1_use_rs2,
    input  wire       i1_reg_write,
    input  wire       i1_is_fp_op,
    input  wire       i1_mem_read,
    input  wire       i1_mem_write,
    input  wire [2:0] i1_branch_type,
    input  wire       i1_is_halt,
    // Non-completing in-flight scoreboard tags
    input  wire       fp_s1_valid,
    input  wire [4:0] fp_s1_rd_id,
    input  wire       fp_s2_valid,
    input  wire [4:0] fp_s2_rd_id,
    input  wire       lsu_s1_valid,
    input  wire       lsu_s1_reg_write,
    input  wire [4:0] lsu_s1_rd_id,
    // Issue outputs
    output wire       issue0,
    output wire       issue1,
    output reg  [1:0] i0_fu,
    output reg  [1:0] i1_fu,
    // Diagnostic / counter flags
    output wire       stall_data,
    output wire       stall_struct,
    output wire       stall_inorder_comp,
    output wire       flag_pair_raw,
    output wire       flag_pair_war,
    output wire       flag_pair_waw,
    output wire       flag_waw_stall
);
    localparam FU_ALU0 = 2'd0;
    localparam FU_ALU1 = 2'd1;
    localparam FU_FPU  = 2'd2;
    localparam FU_LSU  = 2'd3;

    wire i0_is_lsu    = i0_mem_read || i0_mem_write;
    wire i1_is_lsu    = i1_mem_read || i1_mem_write;
    wire i0_is_branch = (i0_branch_type != `BR_NONE);
    wire i1_is_branch = (i1_branch_type != `BR_NONE);

    // Instruction execution latencies
    wire [1:0] i0_lat = (UNIT_LATENCY_MODE != 0) ? 2'd1 :
                        i0_is_fp_op              ? 2'd3 :
                        i0_is_lsu                ? 2'd2 : 2'd1;
    wire [1:0] i1_lat = (UNIT_LATENCY_MODE != 0) ? 2'd1 :
                        i1_is_fp_op              ? 2'd3 :
                        i1_is_lsu                ? 2'd2 : 2'd1;

    // Max remaining cycles of older non-completing instructions in flight
    // fp_s1 -> finishes in 2 more cycles; fp_s2 / lsu_s1 -> finish in 1 more cycle
    wire [1:0] max_inflight_rem = fp_s1_valid                  ? 2'd2 :
                                  (fp_s2_valid || lsu_s1_valid) ? 2'd1 : 2'd0;

    // Helper checks against non-completing in-flight destinations
    wire i0_raw_fp1  = fp_s1_valid && (fp_s1_rd_id != 5'd0) &&
                       ((i0_use_rs1 && (i0_rs1_id == fp_s1_rd_id)) ||
                        (i0_use_rs2 && (i0_rs2_id == fp_s1_rd_id)));
    wire i0_raw_lsu  = lsu_s1_valid && lsu_s1_reg_write && (lsu_s1_rd_id != 5'd0) &&
                       ((i0_use_rs1 && (i0_rs1_id == lsu_s1_rd_id)) ||
                        (i0_use_rs2 && (i0_rs2_id == lsu_s1_rd_id)));
    wire i0_raw_infl = i0_raw_fp1 || i0_raw_lsu;

    wire i0_waw_fp1  = i0_reg_write && (i0_rd_id != 5'd0) && fp_s1_valid && (i0_rd_id == fp_s1_rd_id);
    wire i0_waw_fp2  = i0_reg_write && (i0_rd_id != 5'd0) && fp_s2_valid && (i0_rd_id == fp_s2_rd_id);
    wire i0_waw_lsu  = i0_reg_write && (i0_rd_id != 5'd0) && lsu_s1_valid && lsu_s1_reg_write && (i0_rd_id == lsu_s1_rd_id);
    wire i0_waw_infl = i0_waw_fp1 || i0_waw_fp2 || i0_waw_lsu;

    // Note: if fp_s2 is valid during cycle t, its result is already computed and
    // bypassed by regfile_fp_dual's WB-to-ID bypass; however for I0 WAW safety we
    // still stall if i0_waw_fp2 so younger never writes before older completes.
    wire i0_inorder_stall = (POLICY == 0) && (i0_lat < max_inflight_rem);

    assign issue0 = valid0 && !i0_is_halt && !i0_raw_infl && !i0_waw_infl && !i0_inorder_stall;

    // Intra-pair hazards (I0 -> I1)
    wire pair_raw = i0_reg_write && (i0_rd_id != 5'd0) &&
                    ((i1_use_rs1 && (i1_rs1_id == i0_rd_id)) ||
                     (i1_use_rs2 && (i1_rs2_id == i0_rd_id)));
    wire pair_waw = i0_reg_write && i1_reg_write && (i0_rd_id != 5'd0) && (i0_rd_id == i1_rd_id);
    wire pair_war = i1_reg_write && (i1_rd_id != 5'd0) &&
                    ((i0_use_rs1 && (i0_rs1_id == i1_rd_id)) ||
                     (i0_use_rs2 && (i0_rs2_id == i1_rd_id)));

    wire i1_raw_fp1  = fp_s1_valid && (fp_s1_rd_id != 5'd0) &&
                       ((i1_use_rs1 && (i1_rs1_id == fp_s1_rd_id)) ||
                        (i1_use_rs2 && (i1_rs2_id == fp_s1_rd_id)));
    wire i1_raw_lsu  = lsu_s1_valid && lsu_s1_reg_write && (lsu_s1_rd_id != 5'd0) &&
                       ((i1_use_rs1 && (i1_rs1_id == lsu_s1_rd_id)) ||
                        (i1_use_rs2 && (i1_rs2_id == lsu_s1_rd_id)));
    wire i1_raw_infl = i1_raw_fp1 || i1_raw_lsu;

    wire i1_waw_fp1  = i1_reg_write && (i1_rd_id != 5'd0) && fp_s1_valid && (i1_rd_id == fp_s1_rd_id);
    wire i1_waw_fp2  = i1_reg_write && (i1_rd_id != 5'd0) && fp_s2_valid && (i1_rd_id == fp_s2_rd_id);
    wire i1_waw_lsu  = i1_reg_write && (i1_rd_id != 5'd0) && lsu_s1_valid && lsu_s1_reg_write && (i1_rd_id == lsu_s1_rd_id);
    wire i1_waw_infl = i1_waw_fp1 || i1_waw_fp2 || i1_waw_lsu;

    wire pair_struct       = (i0_is_fp_op && i1_is_fp_op) ||
                             (i0_is_lsu   && i1_is_lsu)   ||
                             (i0_is_branch && i1_is_branch);
    wire i0_branch_barrier = i0_is_branch;
    wire i1_inorder_stall  = (POLICY == 0) &&
                             ((i1_lat < max_inflight_rem) || (i1_lat < i0_lat));

    assign issue1 = issue0 && valid1 && !i1_is_halt &&
                    !pair_raw && !pair_waw && !i1_raw_infl && !i1_waw_infl &&
                    !pair_struct && !i0_branch_barrier && !i1_inorder_stall;

    // FU assignment (branches always assigned to ALU0!)
    always @(*) begin
        i0_fu = FU_ALU0;
        i1_fu = FU_ALU1;

        if (i0_is_fp_op)      i0_fu = FU_FPU;
        else if (i0_is_lsu)   i0_fu = FU_LSU;
        else if (issue1 && i1_is_branch) i0_fu = FU_ALU1; // let I1 branch take ALU0
        else                  i0_fu = FU_ALU0;

        if (i1_is_fp_op)      i1_fu = FU_FPU;
        else if (i1_is_lsu)   i1_fu = FU_LSU;
        else if (i1_is_branch) i1_fu = FU_ALU0;
        else if (i0_fu == FU_ALU0) i1_fu = FU_ALU1;
        else                  i1_fu = FU_ALU0;
    end

    // Diagnostic & counter outputs
    assign flag_pair_raw      = valid0 && valid1 && !i0_is_halt && !i1_is_halt && pair_raw;
    assign flag_pair_war      = valid0 && valid1 && !i0_is_halt && !i1_is_halt && pair_war;
    assign flag_pair_waw      = valid0 && valid1 && !i0_is_halt && !i1_is_halt && pair_waw;
    assign flag_waw_stall     = (valid0 && !i0_is_halt && i0_waw_infl) ||
                                (issue0 && valid1 && !i1_is_halt && (pair_waw || i1_waw_infl));
    assign stall_data         = (valid0 && !i0_is_halt && (i0_raw_infl || i0_waw_infl)) ||
                                (issue0 && valid1 && !i1_is_halt && (pair_raw || pair_waw || i1_raw_infl || i1_waw_infl));
    assign stall_struct       = issue0 && valid1 && !i1_is_halt && !pair_raw && !pair_waw &&
                                !i1_raw_infl && !i1_waw_infl && pair_struct;
    assign stall_inorder_comp = (valid0 && !i0_is_halt && !i0_raw_infl && !i0_waw_infl && i0_inorder_stall) ||
                                (issue0 && valid1 && !i1_is_halt && !pair_raw && !pair_waw &&
                                 !i1_raw_infl && !i1_waw_infl && !pair_struct && !i0_branch_barrier && i1_inorder_stall);
endmodule


// --- M2 new: superscalar_cpu_m2.v ---
// ============================================================================
// superscalar_cpu_m2.v -- Milestone 2 Dual-Issue In-Order Superscalar Core
//   POLICY = 0: Policy A -- In-order issue, IN-ORDER completion
//   POLICY = 1: Policy B -- In-order issue, OUT-OF-ORDER completion
//   UNIT_LATENCY_MODE = 0: Int=1, LSU=2, FP=3 cycles (realistic comparison)
//   UNIT_LATENCY_MODE = 1: All units 1 cycle (Sheet 4 Q1 comparison mode)
//
// Reuses verified M1 modules: decoder, alu_int (2x), alu_fp (via alu_fp_pipe),
// dmem (u_dmem). Testbench hierarchy preserves u_imem.mem, u_dmem.mem,
// u_irf.regs, u_frf.regs.
// ============================================================================

module superscalar_cpu_m2 #(
    parameter POLICY = 0,
    parameter UNIT_LATENCY_MODE = 0,
    parameter IMEM_WORDS = 1024,
    parameter DMEM_WORDS = 1024,
    parameter IMEM_FILE  = "",
    parameter DMEM_FILE  = ""
) (
    input  wire        clk,
    input  wire        rst,
    output reg         halted,
    output wire [31:0] pc_out,
    // Core metrics
    output reg  [31:0] cycle_count,
    output reg  [31:0] instr_committed,
    output reg  [31:0] dual_issue_cycles,
    output reg  [31:0] single_issue_cycles,
    output reg  [31:0] stall_data_hazard,
    output reg  [31:0] stall_structural,
    output reg  [31:0] stall_branch_flush,
    output reg  [31:0] stall_inorder_comp,
    output reg  [31:0] branch_count,
    output reg  [31:0] branch_mispredict_count,
    output reg  [31:0] war_detected_count,
    output reg  [31:0] waw_stall_count,
    // FU busy counters
    output reg  [31:0] alu0_busy_cycles,
    output reg  [31:0] alu1_busy_cycles,
    output reg  [31:0] fpu_busy_cycles,
    output reg  [31:0] lsu_busy_cycles,
    // Cycle-by-cycle debug trace outputs
    output wire        dbg_issue0,
    output wire        dbg_issue1,
    output wire [31:0] dbg_pc0,
    output wire [31:0] dbg_pc1,
    output wire [1:0]  dbg_fu0,
    output wire [1:0]  dbg_fu1,
    output wire        dbg_fp_wb_valid,
    output wire [31:0] dbg_fp_wb_pc,
    output wire        dbg_lsu_wb_valid,
    output wire [31:0] dbg_lsu_wb_pc,
    output wire        dbg_stall_data,
    output wire        dbg_stall_struct,
    output wire        dbg_stall_inorder,
    output wire        dbg_branch_taken
);
    localparam FU_ALU0 = 2'd0;
    localparam FU_ALU1 = 2'd1;
    localparam FU_FPU  = 2'd2;
    localparam FU_LSU  = 2'd3;

    // ------------------------------------------------------------------------
    // Stage 1: Dual Fetch (PC, PC+4)
    // ------------------------------------------------------------------------
    reg  [31:0] pc;
    wire [31:0] imem_rdata0, imem_rdata1;
    assign pc_out = pc;

    imem_dual #(
        .WORDS(IMEM_WORDS),
        .INIT_FILE(IMEM_FILE)
    ) u_imem (
        .addr0 (pc),
        .addr1 (pc + 32'd4),
        .rdata0(imem_rdata0),
        .rdata1(imem_rdata1)
    );

    // 2-entry IF/ID Fetch Buffer
    reg        valid0, valid1;
    reg [31:0] pc0, pc1;
    reg [31:0] instr0, instr1;

    // ------------------------------------------------------------------------
    // Stage 2: Dual Decode (2x verified M1 decoder)
    // ------------------------------------------------------------------------
    wire [3:0]  i0_rd, i0_rs1, i0_rs2;
    wire [4:0]  i0_rd_id, i0_rs1_id, i0_rs2_id;
    wire        i0_use_rs1, i0_use_rs2, i0_rs1_is_fp, i0_rs2_is_fp, i0_dst_is_fp;
    wire        i0_reg_write, i0_mem_read, i0_mem_write, i0_mem_to_reg;
    wire        i0_alu_src_imm, i0_alu_use_shamt, i0_is_fp_op;
    wire [3:0]  i0_alu_op;
    wire [1:0]  i0_fp_op;
    wire [2:0]  i0_branch_type;
    wire        i0_is_halt, i0_is_nop;
    wire [31:0] i0_imm_ext;
    wire [4:0]  i0_shamt;

    decoder u_dec0 (
        .instr(instr0), .rd(i0_rd), .rs1(i0_rs1), .rs2(i0_rs2),
        .rd_id(i0_rd_id), .rs1_id(i0_rs1_id), .rs2_id(i0_rs2_id),
        .use_rs1(i0_use_rs1), .use_rs2(i0_use_rs2),
        .rs1_is_fp(i0_rs1_is_fp), .rs2_is_fp(i0_rs2_is_fp), .dst_is_fp(i0_dst_is_fp),
        .reg_write(i0_reg_write), .mem_read(i0_mem_read), .mem_write(i0_mem_write),
        .mem_to_reg(i0_mem_to_reg), .alu_src_imm(i0_alu_src_imm),
        .alu_use_shamt(i0_alu_use_shamt), .is_fp_op(i0_is_fp_op),
        .alu_op(i0_alu_op), .fp_op(i0_fp_op), .branch_type(i0_branch_type),
        .is_halt(i0_is_halt), .is_nop(i0_is_nop), .imm_ext(i0_imm_ext), .shamt(i0_shamt)
    );

    wire [3:0]  i1_rd, i1_rs1, i1_rs2;
    wire [4:0]  i1_rd_id, i1_rs1_id, i1_rs2_id;
    wire        i1_use_rs1, i1_use_rs2, i1_rs1_is_fp, i1_rs2_is_fp, i1_dst_is_fp;
    wire        i1_reg_write, i1_mem_read, i1_mem_write, i1_mem_to_reg;
    wire        i1_alu_src_imm, i1_alu_use_shamt, i1_is_fp_op;
    wire [3:0]  i1_alu_op;
    wire [1:0]  i1_fp_op;
    wire [2:0]  i1_branch_type;
    wire        i1_is_halt, i1_is_nop;
    wire [31:0] i1_imm_ext;
    wire [4:0]  i1_shamt;

    decoder u_dec1 (
        .instr(instr1), .rd(i1_rd), .rs1(i1_rs1), .rs2(i1_rs2),
        .rd_id(i1_rd_id), .rs1_id(i1_rs1_id), .rs2_id(i1_rs2_id),
        .use_rs1(i1_use_rs1), .use_rs2(i1_use_rs2),
        .rs1_is_fp(i1_rs1_is_fp), .rs2_is_fp(i1_rs2_is_fp), .dst_is_fp(i1_dst_is_fp),
        .reg_write(i1_reg_write), .mem_read(i1_mem_read), .mem_write(i1_mem_write),
        .mem_to_reg(i1_mem_to_reg), .alu_src_imm(i1_alu_src_imm),
        .alu_use_shamt(i1_alu_use_shamt), .is_fp_op(i1_is_fp_op),
        .alu_op(i1_alu_op), .fp_op(i1_fp_op), .branch_type(i1_branch_type),
        .is_halt(i1_is_halt), .is_nop(i1_is_nop), .imm_ext(i1_imm_ext), .shamt(i1_shamt)
    );

    // ------------------------------------------------------------------------
    // Scoreboard Wires from Pipelined Units
    // ------------------------------------------------------------------------
    wire        fp_s1_valid, fp_s2_valid, fp_busy, fp_out_valid;
    wire [4:0]  fp_s1_rd_id, fp_s2_rd_id, fp_out_rd_id;
    wire [3:0]  fp_out_rd;
    wire [31:0] fp_out_result, fp_out_pc;

    wire        lsu_s1_valid, lsu_s1_reg_write, lsu_busy, lsu_out_valid;
    wire        lsu_out_reg_write, lsu_out_dst_is_fp;
    wire [4:0]  lsu_s1_rd_id, lsu_out_rd_id;
    wire [3:0]  lsu_out_rd;
    wire [31:0] lsu_out_rdata, lsu_out_pc;

    // ------------------------------------------------------------------------
    // Stage 3: Pair Hazard, Resource & Policy Issue Controller
    // ------------------------------------------------------------------------
    wire       issue0, issue1;
    wire [1:0] i0_fu, i1_fu;
    wire       stall_data, stall_struct, w_stall_inorder;
    wire       flag_pair_raw, flag_pair_war, flag_pair_waw, flag_waw_stall;

    pair_hazard_and_issue #(
        .POLICY(POLICY),
        .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)
    ) u_issue (
        .valid0(valid0), .valid1(valid1),
        .i0_rs1_id(i0_rs1_id), .i0_rs2_id(i0_rs2_id), .i0_rd_id(i0_rd_id),
        .i0_use_rs1(i0_use_rs1), .i0_use_rs2(i0_use_rs2), .i0_reg_write(i0_reg_write),
        .i0_is_fp_op(i0_is_fp_op), .i0_mem_read(i0_mem_read), .i0_mem_write(i0_mem_write),
        .i0_branch_type(i0_branch_type), .i0_is_halt(i0_is_halt),
        .i1_rs1_id(i1_rs1_id), .i1_rs2_id(i1_rs2_id), .i1_rd_id(i1_rd_id),
        .i1_use_rs1(i1_use_rs1), .i1_use_rs2(i1_use_rs2), .i1_reg_write(i1_reg_write),
        .i1_is_fp_op(i1_is_fp_op), .i1_mem_read(i1_mem_read), .i1_mem_write(i1_mem_write),
        .i1_branch_type(i1_branch_type), .i1_is_halt(i1_is_halt),
        .fp_s1_valid(fp_s1_valid), .fp_s1_rd_id(fp_s1_rd_id),
        .fp_s2_valid(fp_s2_valid), .fp_s2_rd_id(fp_s2_rd_id),
        .lsu_s1_valid(lsu_s1_valid), .lsu_s1_reg_write(lsu_s1_reg_write), .lsu_s1_rd_id(lsu_s1_rd_id),
        .issue0(issue0), .issue1(issue1), .i0_fu(i0_fu), .i1_fu(i1_fu),
        .stall_data(stall_data), .stall_struct(stall_struct),
        .stall_inorder_comp(w_stall_inorder),
        .flag_pair_raw(flag_pair_raw), .flag_pair_war(flag_pair_war),
        .flag_pair_waw(flag_pair_waw), .flag_waw_stall(flag_waw_stall)
    );

    // ------------------------------------------------------------------------
    // Multi-Port Register Files (with internal WB-to-ID bypass!)
    // ------------------------------------------------------------------------
    wire [31:0] irf_r0a, irf_r0b, irf_r1a, irf_r1b;
    wire [31:0] frf_r0a, frf_r0b, frf_r1a, frf_r1b;

    wire alu0_wb_we, alu1_wb_we;
    wire [3:0] alu0_wb_rd, alu1_wb_rd;
    wire [31:0] alu0_result, alu1_result;

    wire lsu_int_we = !halted && lsu_out_valid && lsu_out_reg_write && !lsu_out_dst_is_fp;
    wire lsu_fp_we  = !halted && lsu_out_valid && lsu_out_reg_write &&  lsu_out_dst_is_fp;
    wire fp_wb_we   = !halted && fp_out_valid;

    regfile_int_dual #(.UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)) u_irf (
        .clk(clk), .rst(rst),
        .raddr0a(i0_rs1), .raddr0b(i0_rs2), .raddr1a(i1_rs1), .raddr1b(i1_rs2),
        .rdata0a(irf_r0a), .rdata0b(irf_r0b), .rdata1a(irf_r1a), .rdata1b(irf_r1b),
        .we0(alu0_wb_we), .waddr0(alu0_wb_rd), .wdata0(alu0_result),
        .we1(alu1_wb_we), .waddr1(alu1_wb_rd), .wdata1(alu1_result),
        .we2(lsu_int_we), .waddr2(lsu_out_rd), .wdata2(lsu_out_rdata)
    );

    regfile_fp_dual #(.UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)) u_frf (
        .clk(clk), .rst(rst),
        .raddr0a(i0_rs1), .raddr0b(i0_rs2), .raddr1a(i1_rs1), .raddr1b(i1_rs2),
        .rdata0a(frf_r0a), .rdata0b(frf_r0b), .rdata1a(frf_r1a), .rdata1b(frf_r1b),
        .we0(fp_wb_we),   .waddr0(fp_out_rd),  .wdata0(fp_out_result),
        .we1(lsu_fp_we),  .waddr1(lsu_out_rd), .wdata1(lsu_out_rdata)
    );

    wire [31:0] i0_op_a = i0_rs1_is_fp ? frf_r0a : irf_r0a;
    wire [31:0] i0_op_b = i0_rs2_is_fp ? frf_r0b : irf_r0b;
    wire [31:0] i1_op_a = i1_rs1_is_fp ? frf_r1a : irf_r1a;
    wire [31:0] i1_op_b = i1_rs2_is_fp ? frf_r1b : irf_r1b;

    // ------------------------------------------------------------------------
    // Stage 4: Functional Units (2x Int ALU, 1x FP Pipe, 1x LSU Pipe + dmem)
    // ------------------------------------------------------------------------
    wire alu0_from_i0 = issue0 && (i0_fu == FU_ALU0);
    wire alu0_from_i1 = issue1 && (i1_fu == FU_ALU0);
    wire alu0_active  = !halted && (alu0_from_i0 || alu0_from_i1);

    wire [31:0] alu0_a     = alu0_from_i1 ? i1_op_a : i0_op_a;
    wire [31:0] alu0_raw_b = alu0_from_i1 ? i1_op_b : i0_op_b;
    wire [31:0] alu0_imm   = alu0_from_i1 ? i1_imm_ext : i0_imm_ext;
    wire [4:0]  alu0_shamt = alu0_from_i1 ? i1_shamt : i0_shamt;
    wire        alu0_use_i = alu0_from_i1 ? i1_alu_src_imm : i0_alu_src_imm;
    wire        alu0_use_s = alu0_from_i1 ? i1_alu_use_shamt : i0_alu_use_shamt;
    wire [3:0]  alu0_op    = alu0_from_i1 ? i1_alu_op : i0_alu_op;
    wire [31:0] alu0_b     = alu0_use_i ? alu0_imm : (alu0_use_s ? {27'd0, alu0_shamt} : alu0_raw_b);
    wire [2:0]  alu0_br_ty = alu0_from_i1 ? i1_branch_type : i0_branch_type;
    wire [31:0] alu0_pc    = alu0_from_i1 ? pc1 : pc0;
    wire        alu0_rw    = alu0_from_i1 ? i1_reg_write : i0_reg_write;
    assign alu0_wb_rd      = alu0_from_i1 ? i1_rd : i0_rd;
    assign alu0_wb_we      = alu0_active && alu0_rw;

    alu_int u_alu_int0 (
        .a(alu0_a), .b(alu0_b), .alu_op(alu0_op), .result(alu0_result)
    );

    // Branch evaluation (always routed to ALU0)
    reg br_cond;
    always @(*) begin
        case (alu0_br_ty)
            `BR_BEQ:  br_cond = (alu0_a == alu0_raw_b);
            `BR_BNE:  br_cond = (alu0_a != alu0_raw_b);
            `BR_BGEZ: br_cond = (!alu0_a[31]);
            `BR_BLT:  br_cond = ($signed(alu0_a) < $signed(alu0_raw_b));
            `BR_JMP:  br_cond = 1'b1;
            default:  br_cond = 1'b0;
        endcase
    end
    wire ex_branch_taken   = alu0_active && (alu0_br_ty != `BR_NONE) && br_cond;
    wire ex_is_cond_branch = alu0_active && (alu0_br_ty != `BR_NONE) && (alu0_br_ty != `BR_JMP);
    wire [31:0] ex_branch_target = alu0_pc + 32'd4 + (alu0_imm << 2);

    // ALU 1
    wire alu1_from_i0 = issue0 && (i0_fu == FU_ALU1);
    wire alu1_from_i1 = issue1 && (i1_fu == FU_ALU1);
    wire alu1_active  = !halted && (alu1_from_i0 || alu1_from_i1);

    wire [31:0] alu1_a     = alu1_from_i1 ? i1_op_a : i0_op_a;
    wire [31:0] alu1_raw_b = alu1_from_i1 ? i1_op_b : i0_op_b;
    wire [31:0] alu1_imm   = alu1_from_i1 ? i1_imm_ext : i0_imm_ext;
    wire [4:0]  alu1_shamt = alu1_from_i1 ? i1_shamt : i0_shamt;
    wire        alu1_use_i = alu1_from_i1 ? i1_alu_src_imm : i0_alu_src_imm;
    wire        alu1_use_s = alu1_from_i1 ? i1_alu_use_shamt : i0_alu_use_shamt;
    wire [3:0]  alu1_op    = alu1_from_i1 ? i1_alu_op : i0_alu_op;
    wire [31:0] alu1_b     = alu1_use_i ? alu1_imm : (alu1_use_s ? {27'd0, alu1_shamt} : alu1_raw_b);
    wire        alu1_rw    = alu1_from_i1 ? i1_reg_write : i0_reg_write;
    assign alu1_wb_rd      = alu1_from_i1 ? i1_rd : i0_rd;
    assign alu1_wb_we      = alu1_active && alu1_rw;

    alu_int u_alu_int1 (
        .a(alu1_a), .b(alu1_b), .alu_op(alu1_op), .result(alu1_result)
    );

    // FP Pipe
    wire fp_from_i0 = issue0 && (i0_fu == FU_FPU);
    wire fp_from_i1 = issue1 && (i1_fu == FU_FPU);
    wire fp_in_valid = !halted && (fp_from_i0 || fp_from_i1);

    alu_fp_pipe #(
        .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)
    ) u_fp_pipe (
        .clk(clk), .rst(rst),
        .in_valid(fp_in_valid),
        .in_a    (fp_from_i1 ? i1_op_a  : i0_op_a),
        .in_b    (fp_from_i1 ? i1_op_b  : i0_op_b),
        .in_fp_op(fp_from_i1 ? i1_fp_op : i0_fp_op),
        .in_rd   (fp_from_i1 ? i1_rd    : i0_rd),
        .in_rd_id(fp_from_i1 ? i1_rd_id : i0_rd_id),
        .in_pc   (fp_from_i1 ? pc1      : pc0),
        .out_valid(fp_out_valid), .out_result(fp_out_result),
        .out_rd(fp_out_rd), .out_rd_id(fp_out_rd_id), .out_pc(fp_out_pc),
        .s1_valid(fp_s1_valid), .s1_rd_id(fp_s1_rd_id),
        .s2_valid(fp_s2_valid), .s2_rd_id(fp_s2_rd_id),
        .busy(fp_busy)
    );

    // LSU Pipe + external dmem u_dmem (preserves M1 testbench path dut.u_dmem.mem!)
    wire lsu_from_i0 = issue0 && (i0_fu == FU_LSU);
    wire lsu_from_i1 = issue1 && (i1_fu == FU_LSU);
    wire lsu_in_valid = !halted && (lsu_from_i0 || lsu_from_i1);

    wire        dmem_we;
    wire [31:0] dmem_addr, dmem_wdata, dmem_rdata;

    lsu_pipe #(
        .UNIT_LATENCY_MODE(UNIT_LATENCY_MODE)
    ) u_lsu_pipe (
        .clk(clk), .rst(rst),
        .in_valid     (lsu_in_valid),
        .in_mem_read  (lsu_from_i1 ? i1_mem_read  : i0_mem_read),
        .in_mem_write (lsu_from_i1 ? i1_mem_write : i0_mem_write),
        .in_reg_write (lsu_from_i1 ? i1_reg_write : i0_reg_write),
        .in_dst_is_fp (lsu_from_i1 ? i1_dst_is_fp : i0_dst_is_fp),
        .in_base      (lsu_from_i1 ? i1_op_a      : i0_op_a),
        .in_offset    (lsu_from_i1 ? i1_imm_ext   : i0_imm_ext),
        .in_store_data(lsu_from_i1 ? i1_op_b      : i0_op_b),
        .in_rd        (lsu_from_i1 ? i1_rd        : i0_rd),
        .in_rd_id     (lsu_from_i1 ? i1_rd_id     : i0_rd_id),
        .in_pc        (lsu_from_i1 ? pc1          : pc0),
        .dmem_we(dmem_we), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata),
        .out_valid(lsu_out_valid), .out_reg_write(lsu_out_reg_write), .out_dst_is_fp(lsu_out_dst_is_fp),
        .out_rdata(lsu_out_rdata), .out_rd(lsu_out_rd), .out_rd_id(lsu_out_rd_id), .out_pc(lsu_out_pc),
        .s1_valid(lsu_s1_valid), .s1_reg_write(lsu_s1_reg_write), .s1_rd_id(lsu_s1_rd_id),
        .busy(lsu_busy)
    );

    dmem #(
        .WORDS(DMEM_WORDS),
        .INIT_FILE(DMEM_FILE)
    ) u_dmem (
        .clk  (clk),
        .we   (dmem_we),
        .addr (dmem_addr),
        .wdata(dmem_wdata),
        .rdata(dmem_rdata)
    );

    // ------------------------------------------------------------------------
    // Debug Trace Assignments
    // ------------------------------------------------------------------------
    assign dbg_issue0       = !halted && issue0;
    assign dbg_issue1       = !halted && issue1;
    assign dbg_pc0          = pc0;
    assign dbg_pc1          = pc1;
    assign dbg_fu0          = i0_fu;
    assign dbg_fu1          = i1_fu;
    assign dbg_fp_wb_valid  = !halted && fp_out_valid;
    assign dbg_fp_wb_pc     = fp_out_pc;
    assign dbg_lsu_wb_valid = !halted && lsu_out_valid;
    assign dbg_lsu_wb_pc    = lsu_out_pc;
    assign dbg_stall_data   = !halted && stall_data;
    assign dbg_stall_struct = !halted && stall_struct;
    assign dbg_stall_inorder= !halted && w_stall_inorder;
    assign dbg_branch_taken = !halted && ex_branch_taken;

    // ------------------------------------------------------------------------
    // Sequential Fetch Buffer, HALT Drain & Performance Counters
    // ------------------------------------------------------------------------
    wire halt_at_slot0 = valid0 && i0_is_halt;
    wire halt_at_slot1 = issue0 && valid1 && i1_is_halt;
    wire fus_idle      = !fp_busy && !lsu_busy;

    wire [1:0] issued_this_cyc = (issue0 ? 2'd1 : 2'd0) + (issue1 ? 2'd1 : 2'd0);

    always @(posedge clk) begin
        if (rst) begin
            pc                      <= 32'd0;
            halted                  <= 1'b0;
            valid0                  <= 1'b0;
            valid1                  <= 1'b0;
            pc0                     <= 32'd0;
            pc1                     <= 32'd0;
            instr0                  <= `INSTR_NOP;
            instr1                  <= `INSTR_NOP;
            cycle_count             <= 32'd0;
            instr_committed         <= 32'd0;
            dual_issue_cycles       <= 32'd0;
            single_issue_cycles     <= 32'd0;
            stall_data_hazard       <= 32'd0;
            stall_structural        <= 32'd0;
            stall_branch_flush      <= 32'd0;
            stall_inorder_comp      <= 32'd0;
            branch_count            <= 32'd0;
            branch_mispredict_count <= 32'd0;
            war_detected_count      <= 32'd0;
            waw_stall_count         <= 32'd0;
            alu0_busy_cycles        <= 32'd0;
            alu1_busy_cycles        <= 32'd0;
            fpu_busy_cycles         <= 32'd0;
            lsu_busy_cycles         <= 32'd0;
        end else if (!halted) begin
            // --- Performance Counters ---
            cycle_count <= cycle_count + 32'd1;
            // In-order issue guarantees every issued non-HALT instr retires cleanly
            // (branches only flush younger wrong-path slots in IF/ID, never older FUs)
            instr_committed <= instr_committed + {30'd0, issued_this_cyc};

            if (issue0 && issue1)      dual_issue_cycles   <= dual_issue_cycles + 32'd1;
            else if (issue0)           single_issue_cycles <= single_issue_cycles + 32'd1;

            if (stall_data)            stall_data_hazard   <= stall_data_hazard + 32'd1;
            if (stall_struct)          stall_structural    <= stall_structural + 32'd1;
            if (w_stall_inorder)       stall_inorder_comp  <= stall_inorder_comp + 32'd1;
            if (flag_pair_war)         war_detected_count  <= war_detected_count + 32'd1;
            if (flag_waw_stall)        waw_stall_count     <= waw_stall_count + 32'd1;

            if (ex_branch_taken)       stall_branch_flush  <= stall_branch_flush + 32'd1;
            if (ex_is_cond_branch) begin
                branch_count <= branch_count + 32'd1;
                if (ex_branch_taken)
                    branch_mispredict_count <= branch_mispredict_count + 32'd1;
            end

            if (alu0_active)           alu0_busy_cycles    <= alu0_busy_cycles + 32'd1;
            if (alu1_active)           alu1_busy_cycles    <= alu1_busy_cycles + 32'd1;
            if (fp_in_valid || fp_busy) fpu_busy_cycles    <= fpu_busy_cycles + 32'd1;
            if (lsu_in_valid || lsu_busy) lsu_busy_cycles  <= lsu_busy_cycles + 32'd1;

            // --- Fetch Buffer & PC Update ---
            if (ex_branch_taken) begin
                pc     <= ex_branch_target;
                valid0 <= 1'b0;
                valid1 <= 1'b0;
                instr0 <= `INSTR_NOP;
                instr1 <= `INSTR_NOP;
            end else if (halt_at_slot0) begin
                valid1 <= 1'b0;
                instr1 <= `INSTR_NOP;
                if (fus_idle) begin
                    halted <= 1'b1;
                end
            end else if (halt_at_slot1) begin
                valid0 <= 1'b1;
                pc0    <= pc1;
                instr0 <= instr1;
                valid1 <= 1'b0;
                instr1 <= `INSTR_NOP;
            end else if (!valid0 && !valid1) begin
                valid0 <= 1'b1; pc0 <= pc;          instr0 <= imem_rdata0;
                valid1 <= 1'b1; pc1 <= pc + 32'd4;  instr1 <= imem_rdata1;
                pc     <= pc + 32'd8;
            end else if (issue0 && issue1) begin
                valid0 <= 1'b1; pc0 <= pc;          instr0 <= imem_rdata0;
                valid1 <= 1'b1; pc1 <= pc + 32'd4;  instr1 <= imem_rdata1;
                pc     <= pc + 32'd8;
            end else if (issue0) begin
                valid0 <= valid1; pc0 <= pc1;       instr0 <= instr1;
                valid1 <= 1'b1;   pc1 <= pc;        instr1 <= imem_rdata0;
                pc     <= pc + 32'd4;
            end
        end
    end
endmodule
