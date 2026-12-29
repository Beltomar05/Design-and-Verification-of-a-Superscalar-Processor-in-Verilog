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
`include "ece447_defs.vh"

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
