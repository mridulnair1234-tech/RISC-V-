`timescale 1ns/1ps

module tb_data_mem;

    logic        load, store, clk;
    logic [2:0]  store_funct;
    logic [4:0]  load_funct;
    logic [31:0] add, op_store;
    logic [31:0] mux_out;

    int errors = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    data_mem dut (.*);

    task automatic check(input bit cond,input string msg);
        assert (cond) else begin
            $fdisplay(32'h8000_0002, "ERROR: %s", msg);
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        load = 0; store = 0; store_funct = 3'b0; load_funct = 5'b0;
        add  = 32'd0; op_store = 32'd0;

        // 1. ALU Bypass Check (when load = 0, full 32-bit ALU result in 'add' must pass to mux_out)
        add = 32'hDEAD_BEEF; op_store = 32'h1111_1111; #1;
        $display("ALU BYPASS | load=0 -> mux_out=%h (exp deadbeef)", mux_out);
        check(mux_out == 32'hDEAD_BEEF, "ALU result bypass when load=0 failed!");

        // 2. SW & LW at address 16 (word index 4)
        @(negedge clk);
        store = 1; store_funct = 3'b100; add = 32'd16; op_store = 32'h80FF_7F12;
        @(posedge clk); #1;

        @(negedge clk);
        store = 0; load = 1; load_funct = 5'b00100; add = 32'd16; #1; // LW
        $display("SW -> LW   | mux_out=%h (exp 80ff7f12)", mux_out);
        check(mux_out == 32'h80FF_7F12, "SW/LW failed");

        // 3. LB (sign-ext) vs LBU (zero-ext) on byte 3 (0x80 at address 19)
        add = 32'd19;
        load_funct = 5'b00001; #1; // LB
        $display("LB  (0x80) | mux_out=%h (exp ffffff80)", mux_out);
        check(mux_out == 32'hFFFF_FF80, "Signed LB failed");

        load_funct = 5'b01000; #1; // LBU
        $display("LBU (0x80) | mux_out=%h (exp 00000080)", mux_out);
        check(mux_out == 32'h0000_0080, "Unsigned LBU failed");

        // 4. LH (sign-ext) vs LHU (zero-ext) on upper halfword (0x80FF at address 18)
        add = 32'd18;
        load_funct = 5'b00010; #1; // LH
        check(mux_out == 32'hFFFF_80FF, "Signed LH failed");

        load_funct = 5'b10000; #1; // LHU
        check(mux_out == 32'h0000_80FF, "Unsigned LHU failed");

        // 5. SB at byte offset 1 (address 17) — must ONLY overwrite 7F -> AA!
        @(negedge clk);
        load = 0; store = 1; store_funct = 3'b001; add = 32'd17; op_store = 32'h0000_00AA;
        @(posedge clk); #1;

        @(negedge clk);
        store = 0; load = 1; load_funct = 5'b00100; add = 32'd16; #1;
        $display("SB byte 1  | mux_out=%h (exp 80ffaa12)", mux_out);
        check(mux_out == 32'h80FF_AA12, "SB byte-enable corrupted other bytes!");

        // 6. SH at halfword offset 2 (address 18) — must ONLY overwrite 80FF -> BEEF!
        @(negedge clk);
        load = 0; store = 1; store_funct = 3'b010; add = 32'd18; op_store = 32'h0000_BEEF;
        @(posedge clk); #1;

        @(negedge clk);
        store = 0; load = 1; load_funct = 5'b00100; add = 32'd16; #1;
        $display("SH upper   | mux_out=%h (exp beefaa12)", mux_out);
        check(mux_out == 32'hBEEF_AA12, "SH halfword-enable failed!");

        if (errors > 0)
            $fatal(1, "data_mem testbench FAILED with %0d error(s)!", errors);
        else begin
            $display("--- ALL DATA_MEM TESTS PASSED (0 errors) ---");
            $finish;
        end
    end

endmodule