// ============================================================================
// EDA PLAYGROUND DESIGN BUNDLE -- Milestone 1 Scalar Baseline (ECE447-RISC32)
// Paste into design.sv (set Tools & Simulators -> Icarus Verilog 12.0, Open EPWave)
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



// --- imem.v ---

// ============================================================================
// imem.v -- Behavioral Separate Instruction Memory (Combinational Read)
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


// --- dmem.v ---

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


// --- regfile_int.v ---

// ============================================================================
// regfile_int.v -- 16x32-bit Integer Register File (R0 hardwired to 0)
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


// --- regfile_fp.v ---

// ============================================================================
// regfile_fp.v -- 16x32-bit Floating-Point Register File (F0 IS writable)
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


// --- decoder.v ---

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


// --- alu_int.v ---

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


// --- alu_fp.v ---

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


// --- forwarding_unit.v ---

// ============================================================================
// forwarding_unit.v -- EX-Stage Operand Forwarding (EX/MEM > MEM/WB > RF)
// Uses unified 5-bit register IDs: {is_fp, reg_idx[3:0]} (5'd0 = R0 never fwds).
// ============================================================================

module forwarding_unit (
    input  wire [4:0] ex_rs1_id,
    input  wire [4:0] ex_rs2_id,
    input  wire       ex_use_rs1,
    input  wire       ex_use_rs2,
    input  wire       ex_mem_valid,
    input  wire       ex_mem_reg_write,
    input  wire       ex_mem_mem_to_reg,
    input  wire [4:0] ex_mem_rd_id,
    input  wire       mem_wb_valid,
    input  wire       mem_wb_reg_write,
    input  wire [4:0] mem_wb_rd_id,
    output reg  [1:0] fwd_a,
    output reg  [1:0] fwd_b
);
    wire ex_mem_can_fwd = ex_mem_valid && ex_mem_reg_write &&
                          !ex_mem_mem_to_reg && (ex_mem_rd_id != 5'd0);
    wire mem_wb_can_fwd = mem_wb_valid && mem_wb_reg_write &&
                          (mem_wb_rd_id != 5'd0);

    always @(*) begin
        fwd_a = `FWD_NONE;
        if (ex_use_rs1 && (ex_rs1_id != 5'd0)) begin
            if (ex_mem_can_fwd && (ex_mem_rd_id == ex_rs1_id)) begin
                fwd_a = `FWD_EX_MEM;
            end else if (mem_wb_can_fwd && (mem_wb_rd_id == ex_rs1_id)) begin
                fwd_a = `FWD_MEM_WB;
            end
        end

        fwd_b = `FWD_NONE;
        if (ex_use_rs2 && (ex_rs2_id != 5'd0)) begin
            if (ex_mem_can_fwd && (ex_mem_rd_id == ex_rs2_id)) begin
                fwd_b = `FWD_EX_MEM;
            end else if (mem_wb_can_fwd && (mem_wb_rd_id == ex_rs2_id)) begin
                fwd_b = `FWD_MEM_WB;
            end
        end
    end
endmodule


// --- hazard_unit.v ---

// ============================================================================
// hazard_unit.v -- Load-Use Stall & Branch-Misprediction Flush Control
// Priority: taken branch/jump in EX ALWAYS overrides load-use stall.
// ============================================================================
module hazard_unit (
    input  wire       if_id_valid,
    input  wire [4:0] if_id_rs1_id,
    input  wire [4:0] if_id_rs2_id,
    input  wire       id_use_rs1,
    input  wire       id_use_rs2,
    input  wire       id_ex_valid,
    input  wire       id_ex_mem_read,
    input  wire [4:0] id_ex_rd_id,
    input  wire       ex_branch_taken,
    output wire       pc_stall,
    output wire       if_id_stall,
    output wire       if_id_flush,
    output wire       id_ex_flush,
    output wire       is_load_use_stall
);
    wire rs1_match = id_use_rs1 && (if_id_rs1_id == id_ex_rd_id);
    wire rs2_match = id_use_rs2 && (if_id_rs2_id == id_ex_rd_id);

    assign is_load_use_stall = if_id_valid && id_ex_valid && id_ex_mem_read &&
                               (id_ex_rd_id != 5'd0) && (rs1_match || rs2_match);

    assign pc_stall    = is_load_use_stall && !ex_branch_taken;
    assign if_id_stall = is_load_use_stall && !ex_branch_taken;
    assign if_id_flush = ex_branch_taken;
    assign id_ex_flush = ex_branch_taken || is_load_use_stall;
endmodule


// --- scalar_cpu.v ---

// ============================================================================
// scalar_cpu.v -- Milestone 1 Single-Issue 5-Stage Pipelined Baseline (RV-like)
// Stages: IF -> ID -> EX -> MEM -> WB
// Features:
//   - Separate instruction & data memories
//   - 16x32-bit Integer RF (R0=0) + 16x32-bit FP RF (F0 writable)
//   - Full EX/MEM & MEM/WB forwarding (incl. store-data & branch operands)
//   - WB-to-ID internal register file bypass
//   - Load-use stall detection (1-cycle bubble)
//   - Static predict-not-taken branch handling with 2-cycle flush in EX
//   - Clean HALT pipeline drain
//   - Built-in performance counters for M4 baseline speedup comparison
// ============================================================================

module scalar_cpu #(
    parameter IMEM_WORDS = 1024,
    parameter DMEM_WORDS = 1024,
    parameter IMEM_FILE  = "",
    parameter DMEM_FILE  = ""
) (
    input  wire        clk,
    input  wire        rst,
    output reg         halted,
    output wire [31:0] pc_out,
    output reg  [31:0] cycle_count,
    output reg  [31:0] instr_committed,
    output reg  [31:0] stall_data_hazard,
    output reg  [31:0] stall_branch_flush,
    output reg  [31:0] stall_structural,
    output reg  [31:0] branch_count,
    output reg  [31:0] branch_mispredict_count
);
    // ------------------------------------------------------------------------
    // Stage 1: Instruction Fetch (IF)
    // ------------------------------------------------------------------------
    reg  [31:0] pc;
    wire [31:0] imem_rdata;
    assign pc_out = pc;

    imem #(
        .WORDS(IMEM_WORDS),
        .INIT_FILE(IMEM_FILE)
    ) u_imem (
        .addr (pc),
        .rdata(imem_rdata)
    );

    // ------------------------------------------------------------------------
    // IF/ID Pipeline Register
    // ------------------------------------------------------------------------
    reg        if_id_valid;
    reg [31:0] if_id_pc;
    reg [31:0] if_id_instr;

    // ------------------------------------------------------------------------
    // Stage 2: Instruction Decode (ID)
    // ------------------------------------------------------------------------
    wire [3:0]  id_rd, id_rs1, id_rs2;
    wire [4:0]  id_rd_id, id_rs1_id, id_rs2_id;
    wire        id_use_rs1, id_use_rs2;
    wire        id_rs1_is_fp, id_rs2_is_fp, id_dst_is_fp;
    wire        id_reg_write, id_mem_read, id_mem_write, id_mem_to_reg;
    wire        id_alu_src_imm, id_alu_use_shamt, id_is_fp_op;
    wire [3:0]  id_alu_op;
    wire [1:0]  id_fp_op;
    wire [2:0]  id_branch_type;
    wire        id_is_halt, id_is_nop;
    wire [31:0] id_imm_ext;
    wire [4:0]  id_shamt;

    decoder u_dec (
        .instr        (if_id_instr),
        .rd           (id_rd),
        .rs1          (id_rs1),
        .rs2          (id_rs2),
        .rd_id        (id_rd_id),
        .rs1_id       (id_rs1_id),
        .rs2_id       (id_rs2_id),
        .use_rs1      (id_use_rs1),
        .use_rs2      (id_use_rs2),
        .rs1_is_fp    (id_rs1_is_fp),
        .rs2_is_fp    (id_rs2_is_fp),
        .dst_is_fp    (id_dst_is_fp),
        .reg_write    (id_reg_write),
        .mem_read     (id_mem_read),
        .mem_write    (id_mem_write),
        .mem_to_reg   (id_mem_to_reg),
        .alu_src_imm  (id_alu_src_imm),
        .alu_use_shamt(id_alu_use_shamt),
        .is_fp_op     (id_is_fp_op),
        .alu_op       (id_alu_op),
        .fp_op        (id_fp_op),
        .branch_type  (id_branch_type),
        .is_halt      (id_is_halt),
        .is_nop       (id_is_nop),
        .imm_ext      (id_imm_ext),
        .shamt        (id_shamt)
    );

    // WB signals (forward-declared wires)
    reg        mem_wb_valid;
    reg        mem_wb_reg_write;
    reg        mem_wb_dst_is_fp;
    reg        mem_wb_mem_to_reg;
    reg        mem_wb_is_halt;
    reg [3:0]  mem_wb_rd;
    reg [4:0]  mem_wb_rd_id;
    reg [31:0] mem_wb_result;
    reg [31:0] mem_wb_mem_data;

    wire [31:0] wb_wdata = mem_wb_mem_to_reg ? mem_wb_mem_data : mem_wb_result;
    wire        irf_we   = !halted && mem_wb_valid && mem_wb_reg_write && !mem_wb_dst_is_fp;
    wire        frf_we   = !halted && mem_wb_valid && mem_wb_reg_write &&  mem_wb_dst_is_fp;

    wire [31:0] irf_rdata1, irf_rdata2;
    wire [31:0] frf_rdata1, frf_rdata2;

    regfile_int u_irf (
        .clk   (clk),
        .rst   (rst),
        .raddr1(id_rs1),
        .raddr2(id_rs2),
        .rdata1(irf_rdata1),
        .rdata2(irf_rdata2),
        .we    (irf_we),
        .waddr (mem_wb_rd),
        .wdata (wb_wdata)
    );

    regfile_fp u_frf (
        .clk   (clk),
        .rst   (rst),
        .raddr1(id_rs1),
        .raddr2(id_rs2),
        .rdata1(frf_rdata1),
        .rdata2(frf_rdata2),
        .we    (frf_we),
        .waddr (mem_wb_rd),
        .wdata (wb_wdata)
    );

    wire [31:0] id_op_a = id_rs1_is_fp ? frf_rdata1 : irf_rdata1;
    wire [31:0] id_op_b = id_rs2_is_fp ? frf_rdata2 : irf_rdata2;

    // ------------------------------------------------------------------------
    // ID/EX Pipeline Register
    // ------------------------------------------------------------------------
    reg        id_ex_valid;
    reg [31:0] id_ex_pc;
    reg [31:0] id_ex_op_a;
    reg [31:0] id_ex_op_b;
    reg [31:0] id_ex_imm_ext;
    reg [4:0]  id_ex_shamt;
    reg [3:0]  id_ex_rd;
    reg [4:0]  id_ex_rd_id;
    reg [4:0]  id_ex_rs1_id;
    reg [4:0]  id_ex_rs2_id;
    reg        id_ex_use_rs1;
    reg        id_ex_use_rs2;
    reg        id_ex_dst_is_fp;
    reg        id_ex_reg_write;
    reg        id_ex_mem_read;
    reg        id_ex_mem_write;
    reg        id_ex_mem_to_reg;
    reg        id_ex_alu_src_imm;
    reg        id_ex_alu_use_shamt;
    reg        id_ex_is_fp_op;
    reg [3:0]  id_ex_alu_op;
    reg [1:0]  id_ex_fp_op;
    reg [2:0]  id_ex_branch_type;
    reg        id_ex_is_halt;

    // ------------------------------------------------------------------------
    // EX/MEM Pipeline Register (declared before EX forwarding usage)
    // ------------------------------------------------------------------------
    reg        ex_mem_valid;
    reg        ex_mem_reg_write;
    reg        ex_mem_dst_is_fp;
    reg        ex_mem_mem_read;
    reg        ex_mem_mem_write;
    reg        ex_mem_mem_to_reg;
    reg        ex_mem_is_halt;
    reg [3:0]  ex_mem_rd;
    reg [4:0]  ex_mem_rd_id;
    reg [31:0] ex_mem_result;
    reg [31:0] ex_mem_store_data;

    // ------------------------------------------------------------------------
    // Stage 3: Execute (EX)
    // ------------------------------------------------------------------------
    wire [1:0] fwd_a, fwd_b;
    forwarding_unit u_fwd (
        .ex_rs1_id        (id_ex_rs1_id),
        .ex_rs2_id        (id_ex_rs2_id),
        .ex_use_rs1       (id_ex_use_rs1),
        .ex_use_rs2       (id_ex_use_rs2),
        .ex_mem_valid     (ex_mem_valid),
        .ex_mem_reg_write (ex_mem_reg_write),
        .ex_mem_mem_to_reg(ex_mem_mem_to_reg),
        .ex_mem_rd_id     (ex_mem_rd_id),
        .mem_wb_valid     (mem_wb_valid),
        .mem_wb_reg_write (mem_wb_reg_write),
        .mem_wb_rd_id     (mem_wb_rd_id),
        .fwd_a            (fwd_a),
        .fwd_b            (fwd_b)
    );

    reg [31:0] ex_fwd_a, ex_fwd_b;
    always @(*) begin
        case (fwd_a)
            `FWD_EX_MEM: ex_fwd_a = ex_mem_result;
            `FWD_MEM_WB: ex_fwd_a = wb_wdata;
            default:     ex_fwd_a = id_ex_op_a;
        endcase
        case (fwd_b)
            `FWD_EX_MEM: ex_fwd_b = ex_mem_result;
            `FWD_MEM_WB: ex_fwd_b = wb_wdata;
            default:     ex_fwd_b = id_ex_op_b;
        endcase
    end

    wire [31:0] alu_in_b = id_ex_alu_src_imm   ? id_ex_imm_ext :
                           id_ex_alu_use_shamt ? {27'd0, id_ex_shamt} :
                                                 ex_fwd_b;

    wire [31:0] int_alu_result;
    alu_int u_alu_int (
        .a     (ex_fwd_a),
        .b     (alu_in_b),
        .alu_op(id_ex_alu_op),
        .result(int_alu_result)
    );

    wire [31:0] fp_alu_result;
    alu_fp u_alu_fp (
        .a     (ex_fwd_a),
        .b     (ex_fwd_b),
        .fp_op (id_ex_fp_op),
        .result(fp_alu_result)
    );

    wire [31:0] ex_result     = id_ex_is_fp_op ? fp_alu_result : int_alu_result;
    wire [31:0] ex_store_data = ex_fwd_b;

    // Branch / jump resolution in EX (static predict not-taken)
    wire [31:0] ex_branch_target = id_ex_pc + 32'd4 + (id_ex_imm_ext << 2);
    reg         ex_cond_taken;
    always @(*) begin
        case (id_ex_branch_type)
            `BR_BEQ:  ex_cond_taken = (ex_fwd_a == ex_fwd_b);
            `BR_BNE:  ex_cond_taken = (ex_fwd_a != ex_fwd_b);
            `BR_BGEZ: ex_cond_taken = (!ex_fwd_a[31]);
            `BR_BLT:  ex_cond_taken = ($signed(ex_fwd_a) < $signed(ex_fwd_b));
            `BR_JMP:  ex_cond_taken = 1'b1;
            default:  ex_cond_taken = 1'b0;
        endcase
    end

    wire ex_branch_taken   = id_ex_valid && (id_ex_branch_type != `BR_NONE) && ex_cond_taken;
    wire ex_is_cond_branch = id_ex_valid && (id_ex_branch_type != `BR_NONE) && (id_ex_branch_type != `BR_JMP);

    // ------------------------------------------------------------------------
    // Hazard Unit & HALT Drain Control
    // ------------------------------------------------------------------------
    wire pc_stall, if_id_stall, if_id_flush, id_ex_flush, is_load_use_stall;
    hazard_unit u_hazard (
        .if_id_valid      (if_id_valid),
        .if_id_rs1_id     (id_rs1_id),
        .if_id_rs2_id     (id_rs2_id),
        .id_use_rs1       (id_use_rs1),
        .id_use_rs2       (id_use_rs2),
        .id_ex_valid      (id_ex_valid),
        .id_ex_mem_read   (id_ex_mem_read),
        .id_ex_rd_id      (id_ex_rd_id),
        .ex_branch_taken  (ex_branch_taken),
        .pc_stall         (pc_stall),
        .if_id_stall      (if_id_stall),
        .if_id_flush      (if_id_flush),
        .id_ex_flush      (id_ex_flush),
        .is_load_use_stall(is_load_use_stall)
    );

    wire halt_in_flight = (if_id_valid  && id_is_halt)     ||
                          (id_ex_valid  && id_ex_is_halt)  ||
                          (ex_mem_valid && ex_mem_is_halt) ||
                          (mem_wb_valid && mem_wb_is_halt) ||
                          halted;

    // ------------------------------------------------------------------------
    // Stage 4: Memory (MEM)
    // ------------------------------------------------------------------------
    wire        dmem_we = !halted && ex_mem_valid && ex_mem_mem_write;
    wire [31:0] dmem_rdata;

    dmem #(
        .WORDS(DMEM_WORDS),
        .INIT_FILE(DMEM_FILE)
    ) u_dmem (
        .clk  (clk),
        .we   (dmem_we),
        .addr (ex_mem_result),
        .wdata(ex_mem_store_data),
        .rdata(dmem_rdata)
    );

    // ------------------------------------------------------------------------
    // Sequential Pipeline Register & Counter Updates
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            pc                      <= 32'h0000_0000;
            halted                  <= 1'b0;

            if_id_valid             <= 1'b0;
            if_id_pc                <= 32'h0000_0000;
            if_id_instr             <= `INSTR_NOP;

            id_ex_valid             <= 1'b0;
            id_ex_pc                <= 32'h0000_0000;
            id_ex_op_a              <= 32'h0000_0000;
            id_ex_op_b              <= 32'h0000_0000;
            id_ex_imm_ext           <= 32'h0000_0000;
            id_ex_shamt             <= 5'd0;
            id_ex_rd                <= 4'd0;
            id_ex_rd_id             <= 5'd0;
            id_ex_rs1_id            <= 5'd0;
            id_ex_rs2_id            <= 5'd0;
            id_ex_use_rs1           <= 1'b0;
            id_ex_use_rs2           <= 1'b0;
            id_ex_dst_is_fp         <= 1'b0;
            id_ex_reg_write         <= 1'b0;
            id_ex_mem_read          <= 1'b0;
            id_ex_mem_write         <= 1'b0;
            id_ex_mem_to_reg        <= 1'b0;
            id_ex_alu_src_imm       <= 1'b0;
            id_ex_alu_use_shamt     <= 1'b0;
            id_ex_is_fp_op          <= 1'b0;
            id_ex_alu_op            <= `ALU_ADD;
            id_ex_fp_op             <= `FP_ADD;
            id_ex_branch_type       <= `BR_NONE;
            id_ex_is_halt           <= 1'b0;

            ex_mem_valid            <= 1'b0;
            ex_mem_reg_write        <= 1'b0;
            ex_mem_dst_is_fp        <= 1'b0;
            ex_mem_mem_read         <= 1'b0;
            ex_mem_mem_write        <= 1'b0;
            ex_mem_mem_to_reg       <= 1'b0;
            ex_mem_is_halt          <= 1'b0;
            ex_mem_rd               <= 4'd0;
            ex_mem_rd_id            <= 5'd0;
            ex_mem_result           <= 32'h0000_0000;
            ex_mem_store_data       <= 32'h0000_0000;

            mem_wb_valid            <= 1'b0;
            mem_wb_reg_write        <= 1'b0;
            mem_wb_dst_is_fp        <= 1'b0;
            mem_wb_mem_to_reg       <= 1'b0;
            mem_wb_is_halt          <= 1'b0;
            mem_wb_rd               <= 4'd0;
            mem_wb_rd_id            <= 5'd0;
            mem_wb_result           <= 32'h0000_0000;
            mem_wb_mem_data         <= 32'h0000_0000;

            cycle_count             <= 32'd0;
            instr_committed         <= 32'd0;
            stall_data_hazard       <= 32'd0;
            stall_branch_flush      <= 32'd0;
            stall_structural        <= 32'd0;
            branch_count            <= 32'd0;
            branch_mispredict_count <= 32'd0;
        end else if (!halted) begin
            // --- Performance Counters ---
            cycle_count <= cycle_count + 32'd1;
            if (mem_wb_valid && !mem_wb_is_halt) begin
                instr_committed <= instr_committed + 32'd1;
            end
            if (is_load_use_stall && !ex_branch_taken) begin
                stall_data_hazard <= stall_data_hazard + 32'd1;
            end
            if (ex_branch_taken) begin
                stall_branch_flush <= stall_branch_flush + 32'd2;
            end
            if (ex_is_cond_branch) begin
                branch_count <= branch_count + 32'd1;
                if (ex_branch_taken) begin
                    branch_mispredict_count <= branch_mispredict_count + 32'd1;
                end
            end

            // --- HALT commit ---
            if (mem_wb_valid && mem_wb_is_halt) begin
                halted <= 1'b1;
            end

            // --- PC Update ---
            if (ex_branch_taken) begin
                pc <= ex_branch_target;
            end else if (!pc_stall && !halt_in_flight) begin
                pc <= pc + 32'd4;
            end

            // --- IF/ID ---
            if (if_id_flush) begin
                if_id_valid <= 1'b0;
                if_id_pc    <= 32'h0000_0000;
                if_id_instr <= `INSTR_NOP;
            end else if (!if_id_stall) begin
                if (halt_in_flight) begin
                    if_id_valid <= 1'b0;
                    if_id_pc    <= 32'h0000_0000;
                    if_id_instr <= `INSTR_NOP;
                end else begin
                    if_id_valid <= 1'b1;
                    if_id_pc    <= pc;
                    if_id_instr <= imem_rdata;
                end
            end

            // --- ID/EX ---
            if (id_ex_flush) begin
                id_ex_valid         <= 1'b0;
                id_ex_pc            <= 32'h0000_0000;
                id_ex_op_a          <= 32'h0000_0000;
                id_ex_op_b          <= 32'h0000_0000;
                id_ex_imm_ext       <= 32'h0000_0000;
                id_ex_shamt         <= 5'd0;
                id_ex_rd            <= 4'd0;
                id_ex_rd_id         <= 5'd0;
                id_ex_rs1_id        <= 5'd0;
                id_ex_rs2_id        <= 5'd0;
                id_ex_use_rs1       <= 1'b0;
                id_ex_use_rs2       <= 1'b0;
                id_ex_dst_is_fp     <= 1'b0;
                id_ex_reg_write     <= 1'b0;
                id_ex_mem_read      <= 1'b0;
                id_ex_mem_write     <= 1'b0;
                id_ex_mem_to_reg    <= 1'b0;
                id_ex_alu_src_imm   <= 1'b0;
                id_ex_alu_use_shamt <= 1'b0;
                id_ex_is_fp_op      <= 1'b0;
                id_ex_alu_op        <= `ALU_ADD;
                id_ex_fp_op         <= `FP_ADD;
                id_ex_branch_type   <= `BR_NONE;
                id_ex_is_halt       <= 1'b0;
            end else begin
                id_ex_valid         <= if_id_valid;
                id_ex_pc            <= if_id_pc;
                id_ex_op_a          <= id_op_a;
                id_ex_op_b          <= id_op_b;
                id_ex_imm_ext       <= id_imm_ext;
                id_ex_shamt         <= id_shamt;
                id_ex_rd            <= id_rd;
                id_ex_rd_id         <= id_rd_id;
                id_ex_rs1_id        <= id_rs1_id;
                id_ex_rs2_id        <= id_rs2_id;
                id_ex_use_rs1       <= id_use_rs1;
                id_ex_use_rs2       <= id_use_rs2;
                id_ex_dst_is_fp     <= id_dst_is_fp;
                id_ex_reg_write     <= id_reg_write;
                id_ex_mem_read      <= id_mem_read;
                id_ex_mem_write     <= id_mem_write;
                id_ex_mem_to_reg    <= id_mem_to_reg;
                id_ex_alu_src_imm   <= id_alu_src_imm;
                id_ex_alu_use_shamt <= id_alu_use_shamt;
                id_ex_is_fp_op      <= id_is_fp_op;
                id_ex_alu_op        <= id_alu_op;
                id_ex_fp_op         <= id_fp_op;
                id_ex_branch_type   <= id_branch_type;
                id_ex_is_halt       <= id_is_halt;
            end

            // --- EX/MEM ---
            ex_mem_valid      <= id_ex_valid;
            ex_mem_reg_write  <= id_ex_reg_write;
            ex_mem_dst_is_fp  <= id_ex_dst_is_fp;
            ex_mem_mem_read   <= id_ex_mem_read;
            ex_mem_mem_write  <= id_ex_mem_write;
            ex_mem_mem_to_reg <= id_ex_mem_to_reg;
            ex_mem_is_halt    <= id_ex_is_halt;
            ex_mem_rd         <= id_ex_rd;
            ex_mem_rd_id      <= id_ex_rd_id;
            ex_mem_result     <= ex_result;
            ex_mem_store_data <= ex_store_data;

            // --- MEM/WB ---
            mem_wb_valid      <= ex_mem_valid;
            mem_wb_reg_write  <= ex_mem_reg_write;
            mem_wb_dst_is_fp  <= ex_mem_dst_is_fp;
            mem_wb_mem_to_reg <= ex_mem_mem_to_reg;
            mem_wb_is_halt    <= ex_mem_is_halt;
            mem_wb_rd         <= ex_mem_rd;
            mem_wb_rd_id      <= ex_mem_rd_id;
            mem_wb_result     <= ex_mem_result;
            mem_wb_mem_data   <= dmem_rdata;
        end
    end
endmodule
