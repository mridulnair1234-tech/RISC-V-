`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02.11.2026 15:54:13
// Design Name: 
// Module Name: data_mem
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


module data_mem(input logic load,
input logic store,
input logic [2:0] store_funct,
input logic [4:0] load_funct,
input logic [7:0] add,
input logic [31:0] op_store,
input logic clk,
output logic [31:0] mux_out
    );
  logic [31:0] mem [63:0];
  logic [3:0] pla_byte_en;
  logic [2:0] pla_store_sel;
  logic [31:0] store_mux;
  logic [15:0] load_half_mux;
  logic [7:0] load_byte_mux;
  logic [31:0] load_mux;
   initial begin
    for (int i = 0; i < 64; i++) mem[i] = '0;
  end
  always_comb begin : store_pla
  case ({store_funct,add[1:0]})
    5'b001_00: pla_byte_en = 4'b0001; // byte0
    5'b001_01: pla_byte_en = 4'b0010; // byte1
    5'b001_10: pla_byte_en = 4'b0100; // byte2
    5'b001_11: pla_byte_en = 4'b1000; // byte3
    5'b010_00: pla_byte_en = 4'b0011; // byte0, byte1
    5'b010_10: pla_byte_en = 4'b1100; // byte2, byte3
    5'b100_00: pla_byte_en = 4'b1111; // all bytes
    default:   pla_byte_en = 4'b0000; // not a store, or misaligned SH/SW
  endcase
  
  case ({store_funct, add[1:0]})
    5'b001_00: pla_store_sel = 3'b001; // SB, offset 0
    5'b001_01: pla_store_sel = 3'b010; // SB, offset 1
    5'b001_10: pla_store_sel = 3'b011; // SB, offset 2
    5'b001_11: pla_store_sel = 3'b100; // SB, offset 3
    5'b010_00: pla_store_sel = 3'b101; // SH, offset 0
    5'b010_10: pla_store_sel = 3'b110; // SH, offset 2
    5'b100_00: pla_store_sel = 3'b111; // SW, offset 0
    default:   pla_store_sel = 3'b000; // npla_store_selor misaligned SH/SW
  endcase
  end : store_pla
  
  always_comb begin : store_mux_blk
   case (pla_store_sel)
    3'b001:  store_mux = {24'b0, op_store[7:0]};            // SB, offset 0 -> byte0
    3'b010:  store_mux = {16'b0, op_store[7:0], 8'b0};      // SB, offset 1 -> byte1
    3'b011:  store_mux = {8'b0,  op_store[7:0], 16'b0};     // SB, offset 2 -> byte2
    3'b100:  store_mux = {op_store[7:0], 24'b0};            // SB, offset 3 -> byte3
    3'b101:  store_mux = {16'b0, op_store[15:0]};           // SH, offset 0 -> bytes 1:0
    3'b110:  store_mux = {op_store[15:0], 16'b0};           // SH, offset 2 -> bytes 3:2
    3'b111:  store_mux = op_store;                          // SW
    default: store_mux = '0;  
   endcase
  end : store_mux_blk
  
  always @(posedge clk) begin
  if(store) begin
   if(pla_byte_en[0])
    mem[add[7:2]][7:0]<=store_mux[7:0];
   if(pla_byte_en[1])
    mem[add[7:2]][15:8]<=store_mux[15:8];
    if(pla_byte_en[2])
    mem[add[7:2]][23:16]<=store_mux[23:16];
    if(pla_byte_en[3])
    mem[add[7:2]][31:24]<=store_mux[31:24];
   end
  end
  
  always_comb begin : load_blk
  load_half_mux=0;
  load_byte_mux=0;
  load_mux=0;
  if(load) begin
  case (add[1])
  1'b0:load_half_mux=mem[add[7:2]][15:0];
  1'b1:load_half_mux=mem[add[7:2]][31:16];
  endcase
  
  case (add[1:0])
  2'b00:load_byte_mux=mem[add[7:2]][7:0];
  2'b01:load_byte_mux=mem[add[7:2]][15:8];
  2'b10:load_byte_mux=mem[add[7:2]][23:16];
  2'b11:load_byte_mux=mem[add[7:2]][31:24]; 
  endcase
  
  case (load_funct)
  5'b00001:load_mux={{24{load_byte_mux[7]}},load_byte_mux};  //lb
  5'b00010:load_mux={{16{load_half_mux[15]}},load_half_mux}; //lh
  5'b00100:load_mux=mem[add[7:2]];                           //lw
  5'b01000:load_mux={24'b0,load_byte_mux};                   //lbu
  5'b10000:load_mux={16'b0,load_half_mux};                   //lhu
  default:load_mux=32'b0;                   
  endcase
  end
  end : load_blk
  
  always_comb begin
  mux_out=load?load_mux:op_store;
  end
endmodule



