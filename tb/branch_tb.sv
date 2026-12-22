`timescale 1ns/1ps

module tb_branch;

    logic [31:0] op1, op2;
    logic [5:0]  branch_funct;
    logic        branch_taken;

    int errors = 0;

    branch dut (.*);

    task automatic check(input bit cond,input string msg);
        assert (cond) else begin
            $fdisplay(32'h8000_0002, "ERROR: %s", msg);
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        // 1. Not a branch (branch_funct = 0) -> must NEVER take branch even if op1 == op2
        op1 = 32'd10; op2 = 32'd10; branch_funct = 6'b000000; #1;
        check(branch_taken == 1'b0, "Non-branch falsely asserted branch_taken!");

        // 2. BEQ (000001) & BNE (000010)
        branch_funct = 6'b000001; #1; // BEQ: 10 == 10 -> 1
        $display("BEQ (10,10)   | taken=%b (exp 1)", branch_taken);
        check(branch_taken == 1'b1, "BEQ equal failed");

        op2 = 32'd20; #1;             // BEQ: 10 == 20 -> 0
        check(branch_taken == 1'b0, "BEQ not-equal failed");

        branch_funct = 6'b000010; #1; // BNE: 10 != 20 -> 1
        $display("BNE (10,20)   | taken=%b (exp 1)", branch_taken);
        check(branch_taken == 1'b1, "BNE failed");

        // 3. Signed vs Unsigned Corner Case: op1 = -5 (0xFFFFFFFB), op2 = +3
        op1 = -32'sd5; op2 = 32'd3;

        branch_funct = 6'b000100; #1; // BLT (signed): -5 < 3 -> 1!
        $display("BLT (-5, 3)   | taken=%b (exp 1)", branch_taken);
        check(branch_taken == 1'b1, "Signed BLT (-5 < 3) failed");

        branch_funct = 6'b001000; #1; // BGE (signed): -5 >= 3 -> 0!
        check(branch_taken == 1'b0, "Signed BGE (-5 >= 3) failed");

        branch_funct = 6'b010000; #1; // BLTU (unsigned): 0xFFFFFFFB < 3 -> 0!
        $display("BLTU(-5, 3)   | taken=%b (exp 0)", branch_taken);
        check(branch_taken == 1'b0, "Unsigned BLTU (0xFFFFFFFB < 3) failed");

        branch_funct = 6'b100000; #1; // BGEU (unsigned): 0xFFFFFFFB >= 3 -> 1!
        $display("BGEU(-5, 3)   | taken=%b (exp 1)", branch_taken);
        check(branch_taken == 1'b1, "Unsigned BGEU (0xFFFFFFFB >= 3) failed");

        // 4. Equal boundary on BGE & BGEU (5 >= 5 -> 1)
        op1 = 32'd5; op2 = 32'd5;
        branch_funct = 6'b001000; #1; // BGE
        check(branch_taken == 1'b1, "BGE equality boundary failed");
        branch_funct = 6'b100000; #1; // BGEU
        check(branch_taken == 1'b1, "BGEU equality boundary failed");

        if (errors > 0)
            $fatal(1, "branch testbench FAILED with %0d error(s)!", errors);
        else begin
            $display("--- ALL BRANCH TESTS PASSED (0 errors) ---");
            $finish;
        end
    end

endmodule