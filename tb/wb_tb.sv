`timescale 1ns/1ps

module wb_tb;

    logic [4:0]  rd;
    logic [31:0] data_in;
    logic        clk, rst;
    logic [31:0] reg_p [31:0];

    int errors = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    wb dut (.*);

    task automatic check(input bit cond, input string msg);
        assert (cond) else begin
            $fdisplay(32'h8000_0002, "ERROR: %s", msg);
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        // 1. Reset clears all 32 registers to 0
        rst = 1; rd = 5'd5; data_in = 32'hFFFF_FFFF;
        @(posedge clk); #1;
        for (int i = 0; i < 32; i++) begin
            check(reg_p[i] == 32'd0, "Reset failed to zero register file");
        end
        $display("RESET     | reg_p[0..31] cleared to 0");

        // 2. Write to x1 and x31
        @(negedge clk); rst = 0; rd = 5'd1;  data_in = 32'h1234_5678;
        @(posedge clk); #1;
        check(reg_p[1] == 32'h1234_5678, "Write to x1 failed");

        @(negedge clk); rd = 5'd31; data_in = 32'hCAFE_BABE;
        @(posedge clk); #1;
        check(reg_p[31] == 32'hCAFE_BABE && reg_p[1] == 32'h1234_5678, "Write to x31 failed");
        $display("WRITE     | x1=%h | x31=%h", reg_p[1], reg_p[31]);

        // 3. Overwrite x1 with a new value
        @(negedge clk); rd = 5'd1; data_in = 32'h0000_0099;
        @(posedge clk); #1;
        check(reg_p[1] == 32'h0000_0099 && reg_p[31] == 32'hCAFE_BABE, "Overwrite x1 failed");

        // 4. Attempt write to x0 (MUST stay 0!)
        @(negedge clk); rd = 5'd0; data_in = 32'hDEAD_BEEF;
        @(posedge clk); #1;
        $display("x0 GUARD  | attempted write deadbeef -> reg_p[0]=%h (exp 0)", reg_p[0]);
        check(reg_p[0] == 32'd0, "x0 was overwritten! Must stay hardwired to 0");

        if (errors > 0)
            $fatal(1, "wb testbench FAILED with %0d error(s)!", errors);
        else begin
            $display("--- ALL WB REGISTER FILE TESTS PASSED (0 errors) ---");
            $finish;
        end
    end

endmodule