`timescale 1ns/1ps
import id_ex_pkg1::*;

module tb_ALU;

    logic [31:0] op1, op2, pc1;
    ctrl_s       alu_ops;
    logic [31:0] out, sum;

    int errors = 0;

    ALU dut (.*);

    task automatic check(input bit cond, input string msg);
        assert (cond) else begin
            $fdisplay(32'h8000_0002, "ERROR: %s", msg);
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        pc1 = 32'd104;

        // 1. ADD, LOAD, STORE
        op1 = -32'sd20; op2 = 32'd50;
        alu_ops = '0; alu_ops.add   = 1; #1; check(out == 32'd30 && sum == 32'd30, "ADD failed");
        alu_ops = '0; alu_ops.load  = 1; #1; check(out == 32'd30, "LOAD add failed");
        alu_ops = '0; alu_ops.store = 1; #1; check(out == 32'd30, "STORE add failed");

        // 2. SUB (and verify sum still computes op1 + op2 for JALR!)
        op1 = 32'd15; op2 = 32'd25;
        alu_ops = '0; alu_ops.sub = 1; #1;
        check($signed(out) == -32'sd10 && sum == 32'd40, "SUB or sum failed");

        // 3. Shifts: SHLL, SHRL, SHRA (sign-extended)
        op1 = 32'h0000_000F; op2 = 32'd36; // 36[4:0] = 4
        alu_ops = '0; alu_ops.shll = 1; #1; check(out == 32'h0000_00F0, "SHLL failed");

        op1 = 32'h8000_0000; op2 = 32'd4;
        alu_ops = '0; alu_ops.shrl = 1; #1; check(out == 32'h0800_0000, "SHRL failed");
        alu_ops = '0; alu_ops.shra = 1; #1; check(out == 32'hF800_0000, "SHRA sign-ext failed");

        // 4. Bitwise: AND, OR, XOR
        op1 = 32'hF0F0_AAAA; op2 = 32'h0FF0_5555;
        alu_ops = '0; alu_ops.andr = 1; #1; check(out == 32'h00F0_0000, "AND failed");
        alu_ops = '0; alu_ops.orr  = 1; #1; check(out == 32'hFFF0_FFFF, "OR failed");
        alu_ops = '0; alu_ops.xorr = 1; #1; check(out == 32'hFF00_FFFF, "XOR failed");

        // 5. Signed SLT vs Unsigned SLTU
        op1 = -32'sd10; op2 = 32'd5;
        alu_ops = '0; alu_ops.slt  = 1; #1; check(out == 32'd1, "SLT failed");
        alu_ops = '0; alu_ops.sltu = 1; #1; check(out == 32'd0, "SLTU failed");

        // 6. LUI & AUIPC pass op2
        op1 = 32'h9999_9999; op2 = 32'hABCD_0000;
        alu_ops = '0; alu_ops.lui   = 1; #1; check(out == 32'hABCD_0000, "LUI pass op2 failed");
        alu_ops = '0; alu_ops.auipc = 1; #1; check(out == 32'hABCD_0000, "AUIPC pass op2 failed");

        // 7. JAL & JALR return link address (must select pc1 = 104, while sum still computes op1 + op2!)
        op1 = 32'd200; op2 = 32'd12; pc1 = 32'd104;
        alu_ops = '0; alu_ops.jal  = 1; #1;
        $display("JAL  LINK | out=%0d (exp 104)", out);
        check(out == 32'd104, "JAL pc1 link mux failed");

        alu_ops = '0; alu_ops.jalr = 1; #1;
        $display("JALR LINK | out=%0d (exp 104) | target sum=%0d (exp 212)", out, sum);
        check(out == 32'd104 && sum == 32'd212, "JALR pc1 link mux or sum failed");

        if (errors > 0)
            $fatal(1, "ALU testbench FAILED with %0d error(s)!", errors);
        else begin
            $display("--- ALL ALU + ENCODER TESTS PASSED (0 errors) ---");
            $finish;
        end
    end

endmodule