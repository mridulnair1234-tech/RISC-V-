`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02.11.2026 15:29:59
// Design Name: 
// Module Name: ex_wb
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


module ex_mem(ex_mem_pkg d,
ex_mem_pkg q,
input clk
    );
    
    always_ff @( posedge clk) begin
    d<=q;
    end
endmodule
