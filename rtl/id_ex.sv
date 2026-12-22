`timescale 1ns / 1ps
import id_ex_pkg1::*;

module id_ex (
    input  logic        clk, stall, rst,
    input  ctrl_t       ctrl_d,
    input  logic [4:0]  rd_d,
    input  logic [31:0] op1_d, op2_d, op_store_d,branch_imm_d,
    output ctrl_s       alu_ops,
    output logic [4:0]  load_funct,
    output logic [2:0]  store_funct,
    output logic [5:0]  branch_funct,
    output logic [4:0]  rd_q,
    output logic [31:0] op1_q, op2_q, op_store_q, branch_imm_q
);

    always_ff @(posedge clk) begin
        if (rst || stall) begin
            {alu_ops, load_funct, store_funct, branch_funct, rd_q, op1_q, op2_q, op_store_q,branch_imm_q} <= '0;
        end else begin
            {alu_ops.shll, alu_ops.xorr, alu_ops.orr, alu_ops.andr, alu_ops.sltu, alu_ops.slt} <= ctrl_d.pla_2;
            {alu_ops.shra, alu_ops.shrl, alu_ops.sub, alu_ops.add} <= ctrl_d.pla_1;
            {alu_ops.auipc, alu_ops.lui, alu_ops.jalr, alu_ops.jal, alu_ops.store, alu_ops.load} <= {ctrl_d.pla_opcode[9:6], ctrl_d.pla_opcode[4:3]};
            load_funct   <= ctrl_d.pla_load;
            store_funct  <= ctrl_d.pla_store;
            branch_funct <= ctrl_d.pla_branch;
            rd_q         <= rd_d;
            op1_q        <= op1_d;
            op2_q        <= op2_d;
            op_store_q   <= op_store_d;
            branch_imm_q <=branch_imm_d;
        end
    end

endmodule