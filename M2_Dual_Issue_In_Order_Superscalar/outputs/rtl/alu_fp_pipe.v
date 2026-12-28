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
