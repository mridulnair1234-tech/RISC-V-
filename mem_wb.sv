`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.11.2026 17:21:45
// Design Name: 
// Module Name: mem_wb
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


module mem_wb(input logic[4:0] rd_d,
input logic[31:0] out_d,
input clk,
output logic [4:0]rd_q,
output logic[31:0] out_q
    );
   always_ff @(posedge clk) begin
   rd_q<=rd_d;
   out_q<=out_d;
   end 
    
endmodule
