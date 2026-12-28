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
