`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.11.2026 17:33:31
// Design Name: 
// Module Name: wb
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


module wb(input logic [4:0] rd,
input logic [31:0] data_in,
input clk,
output logic[31:0] reg_p[31:0]
    );
    initial begin
    for(int i=0;i<32;i++) begin
    reg_p[i]=32'b0;
    end
    end
    always_ff @(posedge clk) begin
    if(rd!=5'b0) 
    reg_p[rd]<=data_in;
    end
endmodule
