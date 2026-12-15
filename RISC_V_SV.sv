`timescale 1ns / 1ps



module ALU(input logic [31:0] op1,
input logic [31:0] op2,
input logic [3:0] control,
output logic [31:0] out,
output logic [31:0] sum
 );
    
 always_comb begin
 case (control)
 1,11,12:out=op1+op2;
 2:out=op1-op2;
 3:out=op1<<op2[4:0];
 4:out=op1&op2;
 5:out=op1|op2;
 6:out=op1^op2;
 7:out=op1>>op2[4:0];
 8:out=$signed(op1)>>>op2[4:0];
 9:out=($signed(op1)<$signed(op2))?32'd1:32'd0;
 10:out=(op1<op2)?32'd1:32'd0; 
 15:out=op2;   
 default: out=0;
 endcase
 sum=op1+op2;
 end    
endmodule









