`timescale 1ns / 1ps

module IF (
    input  logic [31:0] imem_rdata,
    input  logic        jal, jalr, branch, clk, rst, stall,
    input  logic [31:0] jal_imm, branch_imm, jalr_imm, u_imm,
    output logic [31:0] pc,
    output logic [31:0] insn_mux,
    output logic [31:0] auipc,
    output logic [31:0] pc1
);
    logic [31:0] pc_mux;
    logic [1:0]  pla_pc_mux;
    logic [31:0] pc2;

    always_ff @(posedge clk) begin
        if (rst) begin
            pc  <= '0;
            pc1 <= '0;
            pc2 <= '0;
        end else if (!stall) begin
            pc  <= pc_mux;
            pc1 <= pc;
            pc2 <= pc1;
        end
    end

    always_comb begin : pla_pc_mux_blk
        casez ({jalr, branch, jal})
            3'b000:  pla_pc_mux = 2'b00; // PC+4
            3'b001:  pla_pc_mux = 2'b01; // JAL
            3'b01?:  pla_pc_mux = 2'b10; // BRANCH
            3'b10?:  pla_pc_mux = 2'b11; // JALR
            default: pla_pc_mux = 2'b00;
        endcase

        casez (pla_pc_mux)
            2'b00: pc_mux = pc + 32'd4;
            2'b01: pc_mux = pc1 + jal_imm;
            2'b10: pc_mux = pc2 + branch_imm;
            2'b11: pc_mux = jalr_imm;
        endcase

        auipc = pc1 + u_imm;
    end : pla_pc_mux_blk

    always_comb begin : insn_mux_blk
        insn_mux = (branch | jal | jalr) ? 32'h00000013 : imem_rdata;
    end : insn_mux_blk
endmodule
