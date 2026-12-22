`timescale 1ns / 1ps
import id_ex_pkg1::*;

module ALU (
    input  logic [31:0] op1,
    input  logic [31:0] op2,
    input  logic [31:0] pc1,
    input  ctrl_s       alu_ops,
    output logic [31:0] out,
    output logic [31:0] sum
);
    logic [3:0]  control;
    logic [31:0] alu_res;

    always_comb begin
        // 16-flag to 4-bit select encoder
        case (1'b1)
            alu_ops.add:                   control = 4'd1;
            alu_ops.sub:                   control = 4'd2;
            alu_ops.shll:                  control = 4'd3;
            alu_ops.andr:                  control = 4'd4;
            alu_ops.orr:                   control = 4'd5;
            alu_ops.xorr:                  control = 4'd6;
            alu_ops.shrl:                  control = 4'd7;
            alu_ops.shra:                  control = 4'd8;
            alu_ops.slt:                   control = 4'd9;
            alu_ops.sltu:                  control = 4'd10;
            alu_ops.load:                  control = 4'd11;
            alu_ops.store:                 control = 4'd12;
            (alu_ops.lui | alu_ops.auipc): control = 4'd15;
            default:                       control = 4'd0;
        endcase

        case (control)
            4'd1, 4'd11, 4'd12: alu_res = op1 + op2;
            4'd2:               alu_res = op1 - op2;
            4'd3:               alu_res = op1 << op2[4:0];
            4'd4:               alu_res = op1 & op2;
            4'd5:               alu_res = op1 | op2;
            4'd6:               alu_res = op1 ^ op2;
            4'd7:               alu_res = op1 >> op2[4:0];
            4'd8:               alu_res = $signed(op1) >>> op2[4:0];
            4'd9:               alu_res = ($signed(op1) < $signed(op2)) ? 32'd1 : 32'd0;
            4'd10:              alu_res = (op1 < op2) ? 32'd1 : 32'd0;
            4'd15:              alu_res = op2;
            default:            alu_res = 32'd0;
        endcase

        // JAL / JALR selects pc1 (= pc2 + 4), otherwise ALU result
        out = (alu_ops.jal | alu_ops.jalr) ? pc1 : alu_res;
        sum = op1 + op2;
    end
endmodule