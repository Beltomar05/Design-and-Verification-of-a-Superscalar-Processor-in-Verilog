// ============================================================================
// forwarding_unit.v — EX-Stage Operand Forwarding (EX/MEM > MEM/WB > RF)
// Uses unified 5-bit register IDs: {is_fp, reg_idx[3:0]} (5'd0 = R0 never fwds).
// ============================================================================
`include "ece447_defs.vh"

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
