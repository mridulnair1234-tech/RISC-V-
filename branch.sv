`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 13.11.2026 16:47:08
// Design Name: 
// Module Name: branch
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


module branch(input logic [31:0] op1,op2,
input logic [5:0] branch_funct,
output logic branch_taken
    );
    logic pla1,pla2,pla3;
    
    always_comb begin
    case ({branch_funct[1:0],!(op1==op2),(op1==op2)})
    4'b1010:pla1=1'b1;
    4'b0101:pla1=1'b1;
    default:pla1=0;
    endcase
    
    case ({branch_funct[3:2],($signed(op1)>$signed(op2))|(op1==op2),($signed(op1)<$signed(op2))})
    4'b1010:pla2=1'b1;
    4'b0101:pla2=1'b1;
    default:pla2=0;
    endcase
    
    case({branch_funct[5:4],(op1>op2|op1==op2),op1<op2})
    4'b1010:pla3=1'b1;
    4'b0101:pla3=1'b1;
    default:pla3=0;
    endcase
    branch_taken=(pla1|pla2|pla3);
    end
endmodule
