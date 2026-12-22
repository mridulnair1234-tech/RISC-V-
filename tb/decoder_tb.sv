`timescale 1ns/1ps
import id_ex_pkg1::*;

module decoder_tb;

    logic [31:0] insn;
    logic        branch, jalr;
    logic [4:0]  rs1, rs2, rd;
    ctrl_t       ctrl;

    int errors = 0;

    decoder dut (.*);

    task automatic check(input bit cond, input string msg);
        assert (cond) else begin
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        branch = 0; jalr = 0;

        // R-Type ADD & SUB
        insn = {7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011}; #1;
        check(ctrl.pla_opcode == 10'b0000000101 && ctrl.pla_1 == 4'b0001 && rs1 == 5'd1 && rs2 == 5'd2 && rd == 5'd3, "ADD failed");

        insn = {7'b0100000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011}; #1;
        check(ctrl.pla_opcode == 10'b0000000101 && ctrl.pla_1 == 4'b0010, "SUB failed");

        // I-Type ADDI negative imm
        insn = {12'hFFC, 5'd1, 3'b000, 5'd5, 7'b0010011}; #1;
        check(ctrl.pla_opcode == 10'b0000000110 && ctrl.pla_1 == 4'b0001 && rd == 5'd5, "ADDI failed");

        // Load LW & Store SW (rd=0 mask)
        insn = {12'd8, 5'd2, 3'b010, 5'd6, 7'b0000011}; #1;
        check(ctrl.pla_load == 5'b00100 && rd == 5'd6, "LW failed");

        insn = {7'd0, 5'd4, 5'd2, 3'b010, 5'd12, 7'b0100011}; #1;
        check(ctrl.pla_store == 3'b100 && rd == 5'd0, "SW failed");

        // Branch BEQ (rd=0 mask) & Flush Check
        insn = {7'd0, 5'd2, 5'd1, 3'b000, 5'd16, 7'b1100011}; #1;
        check(ctrl.pla_branch == 6'b000001 && rd == 5'd0, "BEQ failed");

        insn = {7'd0, 5'd4, 5'd2, 3'b010, 5'd12, 7'b0100011};
        branch = 1; #1;
        check(ctrl.pla_store == 3'b000 && ctrl.pla_opcode == 10'b0000000110 && rd == 5'd0, "Branch flush failed");

        if (errors > 0)
            $fatal(1, "Decoder testbench FAILED with %0d error(s)!", errors);
        else begin
            $display("--- ALL DECODER TESTS PASSED (0 errors) ---");
            $finish;
        end
    end

endmodule
