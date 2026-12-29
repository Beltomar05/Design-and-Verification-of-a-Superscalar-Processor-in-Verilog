// ============================================================================
// scalar_cpu.v — Milestone 1 Single-Issue 5-Stage Pipelined Baseline (RV-like)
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
`include "ece447_defs.vh"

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
