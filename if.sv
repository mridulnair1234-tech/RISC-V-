`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 13.11.2026 15:00:18
// Design Name: 
// Module Name: if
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


module IF(
input logic [31:0] insn_mem[63:0],
input logic jal,jalr,branch,clk,
input logic [31:0] jal_imm,branch_imm,jalr_imm,u_imm,
output logic [31:0] insn_mux,
output logic [31:0] auipc
    );
 logic [31:0] pc,pc1,pc2;
 logic [31:0] pc_mux;
 logic [31:0] pla_pc_mux;
 
 always_ff @(posedge clk) begin
 pc<=pc_mux;
 pc1<=pc;
 pc2<=pc1;
 end
 
  always_comb begin : pla_pc_mux_blk
  casez({jalr,branch,jal})
  3'b000: pla_pc_mux = 2'b00; // PC+4
  3'b001: pla_pc_mux = 2'b01; // JAL
  3'b01?: pla_pc_mux = 2'b10; // BRANCH
  3'b10?: pla_pc_mux = 2'b11; // JALR
  default: pla_pc_mux = 2'b00; // fall back to PC+4
  endcase 
  
  casez (pla_pc_mux)
  2'b00:pc_mux=pc+3'd4;
  2'b01:pc_mux=pc1+jal_imm;
  2'b10:pc_mux=pc2+branch_imm;
  2'b11:pc_mux=jalr_imm;
  endcase
  
  auipc=pc2+u_imm;
  end : pla_pc_mux_blk
  
  always_comb begin : insn_mux_blk
  insn_mux=(branch|jal|jalr)?32'h00000013:insn_mem[pc[7:2]];
  end : insn_mux_blk
    
endmodule
