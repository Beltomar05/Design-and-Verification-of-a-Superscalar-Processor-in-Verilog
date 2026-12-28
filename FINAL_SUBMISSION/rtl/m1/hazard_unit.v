// ============================================================================
// hazard_unit.v — Load-Use Stall & Branch-Misprediction Flush Control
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
