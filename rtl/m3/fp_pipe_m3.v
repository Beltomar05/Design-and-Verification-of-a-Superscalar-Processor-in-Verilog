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
