`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.10.2026 14:19:06
// Design Name: 
// Module Name: imm_gen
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


module imm_gen(input logic [31:0] insn,
input logic [31:0] sum);
logic [31:0] i_imm={{20{insn[31]}},insn[31:20]};
logic [31:0] u_imm={insn[31:12],{12{1'b0}}};
logic [31:0] store_imm={{21{insn[31]}},insn[30:25],insn[11:7]};
logic [31:0] branch_imm={{20{insn[31]}},insn[7],insn[30:25],insn[11:8],1'b0};
logic [31:0] Jal_imm={{12{insn[31]}},insn[19:12],insn[20],insn[30:25],insn[24:21],1'b0};
logic [31:0] Jalr_imm={sum[31:1],1'b0};




















   
    
    
    
endmodule
