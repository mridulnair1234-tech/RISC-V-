`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 31.10.2026 17:14:57
// Design Name: 
// Module Name: id_ex
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
import id_ex_pkg1::*;

module id_ex(input logic clk,
input ctrl_t ctrl_d,
input logic [4:0]  rd_d,op1_d,op2_d,
output ctrl_s alu_ops,
output logic [4:0] load_funct,
output logic [2:0] store_funct,
output logic [5:0] branch_funct,
output logic [4:0]  rd_q,op1_q,op2_q
    );
    always_ff @(posedge clk) begin
   {alu_ops.sll, alu_ops.xorr, alu_ops.orr, alu_ops.andr, alu_ops.sltu, alu_ops.slt} <= ctrl_d.pla_2;
   {alu_ops.add, alu_ops.sub, alu_ops.shrl, alu_ops.shra}<=ctrl_d.pla_1;
   load_funct<=ctrl_d.pla_load;
   store_funct<=ctrl_d.pla_store;
   branch_funct<=ctrl_d.pla_branch;
   rd_q<=rd_d;
   op1_q<=op1_d;
   op2_q<=op2_d;
   
    end
    
endmodule
