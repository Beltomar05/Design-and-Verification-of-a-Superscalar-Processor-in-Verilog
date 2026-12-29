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
`include "ece447_defs.vh"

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
