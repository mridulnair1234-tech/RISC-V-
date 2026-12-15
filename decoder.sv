import id_ex_pkg1 ::*;


module decoder(
input logic [31:0] insn,
input logic branch,
input logic jalr,
output logic [4:0] rs1,
output logic [4:0] rs2,
output logic [4:0] rd,
output logic [5:0] pla_2,
output logic [3:0] pla_1,
output logic [9:0] pla_opcode,
output logic [4:0] pla_load,
output logic [2:0] pla_store,
output logic [5:0] pla_branch,
output ctrl_t ctrl);

logic [31:0] insn_mux;
logic [6:0] opcode;
logic[2:0] funct_3;

always_comb begin : insn_sel
insn_mux=(branch|jalr)?32'h00000013:insn;
end : insn_sel

always_comb begin 
opcode=insn_mux[6:0];
funct_3=insn_mux[14:12];
end


always_comb begin : pla_opcode_blk
  casez (opcode)
    
    7'b0010011: pla_opcode = 10'b0000000110; // op imm
    7'b0110011: pla_opcode = 10'b0000000101; // op reg
    7'b0000011: pla_opcode = 10'b0000001000; // load
    7'b0100011: pla_opcode = 10'b0000010000; // store
    7'b1100011: pla_opcode = 10'b0000100000; // branch
    7'b1101111: pla_opcode = 10'b0001000000; // jal
    7'b1100111: pla_opcode = 10'b0010000000; // jalr
    7'b0110111: pla_opcode = 10'b0100000000; // lui
    7'b0010111: pla_opcode = 10'b1000000000; // auipc
    default:    pla_opcode = 10'b0000000000; // unknown opcode, no control asserted
  endcase

end: pla_opcode_blk

always_comb begin : pla_2_blk
  casez ({funct_3,pla_opcode[2]})
    4'b0101: pla_2 = 6'b000001; // slt
    4'b0111: pla_2 = 6'b000010; // sltu
    4'b1111: pla_2 = 6'b000100; // and
    4'b1101: pla_2 = 6'b001000; // or
    4'b1001: pla_2 = 6'b010000; // xor
    4'b0011: pla_2 = 6'b100000; // sll
    default: pla_2 = 6'b000000; // no ALU op selected
  endcase 
end : pla_2_blk


always_comb begin : pla_1_blk
  casez ({insn_mux[30], funct_3, pla_opcode[1:0]})
  
    6'b0_000_01: pla_1 = 4'b0001; // add (op reg)
    6'b1_000_01: pla_1 = 4'b0010; // sub (op reg)
    6'b?_000_10: pla_1 = 4'b0001; // add (op imm, bit 5 is x)
    6'b0_101_01: pla_1 = 4'b0100; // shrl (op reg)
    6'b1_101_01: pla_1 = 4'b1000; // shra (op reg)
    6'b0_101_10: pla_1 = 4'b0100; // shrl (op imm)
    6'b1_101_10: pla_1 = 4'b1000; // shra (op imm)
    default:     pla_1 = 4'b0000; // no op selected
  endcase
end : pla_1_blk

always_comb begin : pla_load_blk
 
  casez({pla_opcode[3],funct_3})
    4'b1_000: pla_load = 5'b00001; // LB
    4'b1_001: pla_load = 5'b00010; // LH
    4'b1_010: pla_load = 5'b00100; // LW
    4'b1_100: pla_load = 5'b01000; // LBU
    4'b1_101: pla_load = 5'b10000; // LHU
    default:  pla_load = 5'b00000; // not a load, or unsupported funct3

  endcase
end : pla_load_blk


always_comb begin : store_pla
  casez ({pla_opcode[4], funct_3})
   
    4'b1_000: pla_store = 3'b001; // SB
    4'b1_001: pla_store = 3'b010; // SH
    4'b1_010: pla_store = 3'b100; // SW
    default:  pla_store = 3'b000; // not a store, or unsupported funct3
  endcase
end : store_pla

always_comb begin : branch_pla
  casez ({pla_opcode[5], funct_3})

    4'b1_000: pla_branch = 6'b000001; // BEQ
    4'b1_001: pla_branch = 6'b000010; // BNE
    4'b1_100: pla_branch = 6'b000100; // BLT
    4'b1_101: pla_branch = 6'b001000; // BGE
    4'b1_110: pla_branch = 6'b010000; // BLTU
    4'b1_111: pla_branch = 6'b100000; // BGEU
    default:  pla_branch = 6'b000000; // not a branch, or unsupported funct3 (010, 011)
  endcase
end : branch_pla

always_comb begin : rd_blk
  if (pla_opcode[4]|pla_opcode[5])
   rd=5'd0;

  else 
   rd=insn_mux[11:7];
end : rd_blk

always_comb begin : rs1_rs2
  rs1=insn_mux[19:15];
  rs2=insn_mux[24:20];
end : rs1_rs2

assign ctrl= '{ pla_2: pla_2, pla_1: pla_1,
                pla_opcode: pla_opcode, pla_load: pla_load,
                pla_store: pla_store, pla_branch: pla_branch};

endmodule