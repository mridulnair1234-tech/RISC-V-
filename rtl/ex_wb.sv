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

import ex_mem_pkg::*;
module ex_mem(input ex_mem_t d,
output ex_mem_t q,
input clk,
input rst
    );
    
    always_ff @(posedge clk ) begin
        if (rst)
            q <= '0;
        else
            q <= d;
    end
endmodule
