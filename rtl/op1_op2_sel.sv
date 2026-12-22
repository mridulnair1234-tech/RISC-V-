`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.11.2026 12:50:00
// Design Name: 
// Module Name: op1_op2_sel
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


module op1_op2_sel(input logic[31:0] reg_p[31:0],
input logic [31:0] i_imm,
input logic [31:0] u_imm,
input logic [31:0] store_imm,
input logic [31:0] auipc,
input logic [9:0] pla_opcode,
input logic load,
input logic[4:0] rd_ex, rd_wb, rd_mem,
input logic [31:0] op_ex, op_mem, op_wb,
input logic[4:0] rs1,rs2,
output logic [31:0] mux_op1, mux_op2,mux_op_store1,
output logic stall 
    );
    
    logic [1:0] pla_rd_ex,pla_rd_mem,pla_rd_wb;
    logic [1:0] pla_store_op;
    logic [2:0] pla_op2;
    logic [2:0] pla_op1;
    logic [31:0] mux_regp2,mux_regp2_;
    logic [31:0] mux_regp1,mux_regp1_;
    logic [31:0] mux_op_store2;
    logic [2:0] pla_mux_regp2;
    
    always_comb begin : pla_rd_blk
    
    pla_rd_ex  = (rd_ex  != 5'd0) ? {(rs2 == rd_ex),  (rs1 == rd_ex)}  : 2'b00;
    pla_rd_mem = (rd_mem != 5'd0) ? {(rs2 == rd_mem), (rs1 == rd_mem)} : 2'b00;
    pla_rd_wb  = (rd_wb  != 5'd0) ? {(rs2 == rd_wb),  (rs1 == rd_wb)}  : 2'b00;
   
    end : pla_rd_blk
    
    always_comb begin : pla_op_blk
    casez ({ (pla_opcode[0] | pla_opcode[5]), load, pla_rd_ex[1], pla_rd_mem[1], pla_rd_wb[1] })
        5'b101??: pla_op2 = 3'b001;   // EX
        5'b1?01?: pla_op2 = 3'b010;   // MEM
        5'b1?001: pla_op2 = 3'b011;   // WB
        5'b111??: pla_op2 = 3'b100;   // ZERO
        default:  pla_op2 = 3'b000;
    endcase
    casez ({ (pla_opcode[6] | pla_opcode[8] | pla_opcode[9]), load, pla_rd_ex[0], pla_rd_mem[0], pla_rd_wb[0] })
        5'b001??: pla_op1 = 3'b001;   // EX
        5'b0?01?: pla_op1 = 3'b010;   // MEM
        5'b0?001: pla_op1 = 3'b011;   // WB
        5'b011??: pla_op1 = 3'b100;   // ZERO
        default:  pla_op1 = 3'b000;
    endcase
    casez ({load,pla_rd_ex})
        3'b11?:stall=1'b1;
        3'b1?1:stall=1'b1;
        default:stall='0;
    endcase
    casez({ pla_rd_ex[1], pla_rd_mem[1], pla_rd_wb[1]})
        3'b1??: pla_store_op=2'b01;
        3'b01?: pla_store_op=2'b10;
        3'b001: pla_store_op=2'b11; 
        default:pla_store_op=2'b00; 
    endcase
    end : pla_op_blk
    
    always_comb begin : mux_op_blk
    case(pla_op1)
    3'b000:mux_op1=mux_regp1;
    3'b001:mux_op1=op_ex;
    3'b010:mux_op1=op_mem;
    3'b011:mux_op1=op_wb;
    3'b100:mux_op1=32'b0;
    default:mux_op1=32'b0;
    endcase
    case(pla_op2)
    3'b000:mux_op2=mux_regp2;
    3'b001:mux_op2=op_ex;
    3'b010:mux_op2=op_mem;
    3'b011:mux_op2=op_wb;
    3'b100:mux_op2=32'b0;
    default:mux_op2=32'b0;
    endcase
    case(pla_store_op)
    2'b00:mux_op_store1=mux_op_store2;
    2'b01:mux_op_store1=op_ex;
    2'b10:mux_op_store1=op_mem;
    2'b11:mux_op_store1=op_wb;
    endcase
    
    end : mux_op_blk
    
     always_comb begin : mux_regp_blk
     
     mux_regp1_=reg_p[rs1];
     mux_regp2_=reg_p[rs2];
     case({pla_opcode[9:3],pla_opcode[1:0]})
      9'b000000001: pla_mux_regp2 = 3'b001;   // RS2 REG REG
      9'b000000010: pla_mux_regp2 = 3'b010;   // IMM1 REG IMM
      9'b000000100: pla_mux_regp2 = 3'b010;   // IMM1 LOAD
      9'b000001000: pla_mux_regp2 = 3'b011;   // IMM2 STORE
      9'b000010000: pla_mux_regp2 = 3'b001;   // RS2 BRANCH
      9'b000100000: pla_mux_regp2 = 3'b000;   // 0-JAL
      9'b001000000: pla_mux_regp2 = 3'b010;   // IMM1 JALR
      9'b010000000: pla_mux_regp2 = 3'b100;   // LUI
      9'b100000000: pla_mux_regp2 = 3'b101;   // AUIPC
      default:      pla_mux_regp2 = 3'b000;
     endcase
     
     case(pla_mux_regp2)
     3'b000:mux_regp2='0;
     3'b001:mux_regp2=mux_regp2_;
     3'b010:mux_regp2=i_imm;
     3'b011:mux_regp2=store_imm;
     3'b100:mux_regp2=u_imm;
     3'b101:mux_regp2=auipc;
     default:mux_regp2=32'b0;
     endcase
     
     mux_regp1 = (pla_opcode[9] | pla_opcode[8] | pla_opcode[6]) ? 32'b0 : mux_regp1_;
     mux_op_store2=pla_opcode[4]?mux_regp2_:32'd0;
     end : mux_regp_blk
     
     
    
endmodule
