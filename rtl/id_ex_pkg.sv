`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 31.10.2026 17:39:08
// Design Name: 
// Module Name: id_ex_pkg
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


package id_ex_pkg1;
typedef struct packed {

   
    logic [5:0] pla_2;
    logic [3:0] pla_1;
    logic [9:0] pla_opcode;
    logic [4:0] pla_load;
    logic [2:0] pla_store;
    logic [5:0] pla_branch;

}ctrl_t;

typedef struct packed {

    logic add, sub, shll, andr, orr, xorr, shrl, shra, slt, sltu, load, store, jal, jalr, lui, auipc;
    
}ctrl_s;

typedef struct packed{
    logic [4:0] load_funct;
    logic [2:0] store_funct;
}ctrl_ls;

typedef struct packed{
 logic s;
}k;

endpackage : id_ex_pkg1

package ex_mem_pkg;

  typedef struct packed {
    logic [4:0]  rd;
    logic        load;
    logic        store;
    logic [2:0]  store_funct;   // one-hot: [2]=SW, [1]=SH, [0]=SB
    logic [4:0]  load_funct;    // one-hot: [4]=LHU ... [0]=LB
    logic [31:0] out;           // ALU result / memory address
    logic [31:0] op_store;      // rs2 value to be stored
  } ex_mem_t;                   // 5+1+1+3+5+32+32 = 79 bits

endpackage : ex_mem_pkg






