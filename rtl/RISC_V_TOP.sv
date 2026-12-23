`timescale 1ns / 1ps
import id_ex_pkg1::*;
import ex_mem_pkg::*;

module riscv_top (
     input  logic       clk,
    input  logic        rst,
    input  logic [31:0] imem_rdata,
    input logic [31:0] dmem_rdata,
    output logic [31:0] imem_addr,
    output logic [31:0] debug_wb_data,
    output logic [4:0]  debug_wb_rd,
    output logic [31:0] dmem_wdata,
    output logic [5:0] dmem_addr,
    output logic [3:0] strb
);

    // Instruction Memory (64 x 32-bit words)
   

    // --- IF Stage Signals ---
    logic [31:0] insn_if, auipc_id, pc1_if;

    // --- ID Stage Signals ---
    logic [31:0] insn_id;
    logic [4:0]  rs1_id, rs2_id, rd_id;
    ctrl_t       ctrl_id;

    logic [31:0] i_imm_id, u_imm_id, store_imm_id, branch_imm_id, jal_imm_id, jalr_imm_ex;
    logic [31:0] mux_op1_id, mux_op2_id, mux_op_store_id;
    logic        stall_id;

    // --- EX Stage Signals ---
    ctrl_s       alu_ops_ex;
    logic [4:0]  load_funct_ex, rd_ex;
    logic [2:0]  store_funct_ex;
    logic [5:0]  branch_funct_ex;
    logic [31:0] op1_ex, op2_ex, op_store_ex, branch_imm_ex;
    logic [31:0] alu_out_ex, alu_sum_ex;
    logic        branch_taken_ex;

    // --- MEM Stage Signals ---
    ex_mem_t     ex_mem_d, ex_mem_q;
    logic [31:0] mem_mux_out;

    // --- WB Stage Signals ---
    logic [4:0]  rd_wb;
    logic [31:0] out_wb;
    logic [31:0] reg_p_wb [31:0];

    // 1. Instruction Fetch (IF)
    IF u_if (
        .imem_rdata   (imem_rdata),
        .jal        (ctrl_id.pla_opcode[6]),
        .jalr       (alu_ops_ex.jalr),
        .branch     (branch_taken_ex),
        .clk        (clk),
        .rst        (rst),
        .stall      (stall_id),
        .jal_imm    (jal_imm_id),
        .branch_imm (branch_imm_ex),
        .jalr_imm   (jalr_imm_ex),
        .u_imm      (u_imm_id),
        .insn_mux   (insn_if),
        .auipc      (auipc_id),
        .pc1        (pc1_if),
        .pc         (imem_addr)
    );

    // 2. IF/ID Pipeline Register
    if_id u_if_id (
        .insn_d (insn_if),
        .clk    (clk),
        .rst    (rst),
        .stall  (stall_id),
        .insn_q (insn_id)
    );

    // 3. Instruction Decode (ID)
    decoder u_decoder (
        .insn       (insn_id),
        .branch     (branch_taken_ex),
        .jalr       (alu_ops_ex.jalr),
        .rs1        (rs1_id),
        .rs2        (rs2_id),
        .rd         (rd_id),
        .ctrl       (ctrl_id)
    );

    imm_gen u_imm_gen (
        .insn       (insn_id),
        .sum        (alu_sum_ex),
        .i_imm      (i_imm_id),
        .u_imm      (u_imm_id),
        .store_imm  (store_imm_id),
        .branch_imm (branch_imm_id),
        .jal_imm    (jal_imm_id),
        .jalr_imm   (jalr_imm_ex)
    );

    op1_op2_sel u_op_sel (
        .reg_p         (reg_p_wb),
        .i_imm         (i_imm_id),
        .u_imm         (u_imm_id),
        .store_imm     (store_imm_id),
        .auipc         (auipc_id),
        .pla_opcode    (ctrl_id.pla_opcode),
        .load          (alu_ops_ex.load),
        .rd_ex         (rd_ex),
        .rd_mem        (ex_mem_q.rd),
        .rd_wb         (rd_wb),
        .op_ex         (alu_out_ex),
        .op_mem        (mem_mux_out),
        .op_wb         (out_wb),
        .rs1           (rs1_id),
        .rs2           (rs2_id),
        .mux_op1       (mux_op1_id),
        .mux_op2       (mux_op2_id),
        .mux_op_store1 (mux_op_store_id),
        .stall         (stall_id)
    );

    // 4. ID/EX Pipeline Register
    id_ex u_id_ex (
        .clk          (clk),
        .stall        (stall_id),
        .rst          (rst),
        .ctrl_d       (ctrl_id),
        .rd_d         (rd_id),
        .op1_d        (mux_op1_id),
        .op2_d        (mux_op2_id),
        .op_store_d   (mux_op_store_id),
        .branch_imm_d (branch_imm_id),
        .alu_ops      (alu_ops_ex),
        .load_funct   (load_funct_ex),
        .store_funct  (store_funct_ex),
        .branch_funct (branch_funct_ex),
        .rd_q         (rd_ex),
        .op1_q        (op1_ex),
        .op2_q        (op2_ex),
        .op_store_q   (op_store_ex),
        .branch_imm_q (branch_imm_ex)
    );

    // 5. Execute (EX): ALU + Branch Unit
    ALU u_alu (
        .op1     (op1_ex),
        .op2     (op2_ex),
        .pc1     (pc1_if),
        .alu_ops (alu_ops_ex),
        .out     (alu_out_ex),
        .sum     (alu_sum_ex)
    );

    branch u_branch (
        .op1          (op1_ex),
        .op2          (op2_ex),
        .branch_funct (branch_funct_ex),
        .branch_taken (branch_taken_ex)
    );

    // 6. EX/MEM Pipeline Register
    assign ex_mem_d = '{
        rd:          rd_ex,
        load:        alu_ops_ex.load,
        store:       alu_ops_ex.store,
        store_funct: store_funct_ex,
        load_funct:  load_funct_ex,
        out:         alu_out_ex,
        op_store:    op_store_ex
    };

    ex_mem u_ex_mem (
        .d   (ex_mem_d),
        .q   (ex_mem_q),
        .clk (clk),
        .rst (rst)
    );

    // 7. Data Memory (MEM)
    data_mem u_data_mem (
        .load        (ex_mem_q.load),
        .store       (ex_mem_q.store),
        .store_funct (ex_mem_q.store_funct),
        .load_funct  (ex_mem_q.load_funct),
        .add         (ex_mem_q.out),
        .op_store    (ex_mem_q.op_store),
        .mux_out     (mem_mux_out),
        .dmem_wdata  (dmem_wdata),
        .dmem_rdata  (dmem_rdata),
        .dmem_addr   (dmem_addr),
        .strb        (strb)
    );

    // 8. MEM/WB Pipeline Register & Writeback Register File (WB)
    mem_wb u_mem_wb (
        .rd_d  (ex_mem_q.rd),
        .out_d (mem_mux_out),
        .clk   (clk),
        .rst   (rst),
        .rd_q  (rd_wb),
        .out_q (out_wb)
    );

    wb u_wb (
        .rd      (rd_wb),
        .data_in (out_wb),
        .clk     (clk),
        .rst     (rst),
        .reg_p   (reg_p_wb)
    );

    // Synthesis-safe debug outputs
    assign debug_wb_data = out_wb;
    assign debug_wb_rd   = rd_wb;

endmodule