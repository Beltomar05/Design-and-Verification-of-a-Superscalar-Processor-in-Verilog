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
`include "ece447_defs.vh"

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
