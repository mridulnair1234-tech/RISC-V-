`timescale 1ns/1ps

module op1_op2_sel_tb;

    logic [31:0] reg_p [31:0];
    logic [31:0] i_imm, u_imm, store_imm, auipc;
    logic [9:0]  pla_opcode;
    logic        load;
    logic [4:0]  rd_ex, rd_wb, rd_mem;
    logic [31:0] op_ex, op_mem, op_wb;
    logic [4:0]  rs1, rs2;
    logic [31:0] mux_op1, mux_op2,mux_op_store1;
    logic        stall;

    int errors = 0;

    op1_op2_sel dut (.*);

    task automatic check(input bit cond, input string msg);
        assert (cond) else begin
            $fdisplay(32'h8000_0002, "ERROR: %s", msg);
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        // Preload register file: x0=0, x1=10, x2=20, x3=30...
        for (int i = 0; i < 32; i++) reg_p[i] = i * 10;

        i_imm = 32'd111; store_imm = 32'd222; u_imm = 32'hABCD_0000; auipc = 32'h0000_5000;
        load = 0; rd_ex = 0; rd_mem = 0; rd_wb = 0;
        op_ex = 32'h1111_1111; op_mem = 32'h2222_2222; op_wb = 32'h3333_3333;

        // 1. Normal OP-REG (ADD x5, x1, x2 -> op1=10, op2=20, no hazard)
        pla_opcode = 10'b0000000101; rs1 = 5'd1; rs2 = 5'd2; #1;
        $display("OP-REG  | op1=%0d (exp 10) | op2=%0d (exp 20) | stall=%b", mux_op1, mux_op2, stall);
        check(mux_op1 == 32'd10 && mux_op2 == 32'd20 && stall == 1'b0, "Normal OP-REG read failed");

        // 2. OP-IMM (ADDI -> op1=reg[rs1], op2=i_imm even if rd_ex matches rs2!)
        pla_opcode = 10'b0000000110; rs1 = 5'd1; rs2 = 5'd2; rd_ex = 5'd2; #1;
        $display("OP-IMM  | op1=%0d (exp 10) | op2=%0d (exp 111)", mux_op1, mux_op2);
        check(mux_op1 == 32'd10 && mux_op2 == 32'd111, "OP-IMM mux failed");
        rd_ex = 5'd0;

        // 3. STORE & LUI & AUIPC Immediate Paths
        pla_opcode = 10'b0000010000; rs1 = 5'd3; #1; // STORE
        check(mux_op1 == 32'd30 && mux_op2 == 32'd222, "STORE mux failed");

        pla_opcode = 10'b0100000000; rs1 = 5'd3; #1; // LUI (op1 must be 0!)
        check(mux_op1 == 32'd0 && mux_op2 == 32'hABCD_0000, "LUI mux failed");

        pla_opcode = 10'b1000000000; rs1 = 5'd3; #1; // AUIPC (op1 must be 0!)
        check(mux_op1 == 32'd0 && mux_op2 == 32'h0000_5000, "AUIPC mux failed");

        // 4. Forwarding Priority Check (EX > MEM > WB when ALL THREE match x3!)
        pla_opcode = 10'b0000000101; rs1 = 5'd3; rs2 = 5'd4;
        rd_ex = 5'd3; rd_mem = 5'd3; rd_wb = 5'd3; #1;
        $display("FWD EX  | op1=%h (expect 11111111)", mux_op1);
        check(mux_op1 == 32'h1111_1111, "EX forwarding priority failed");

        rd_ex = 5'd9; #1; // EX doesn't match anymore -> MEM must win over WB!
        $display("FWD MEM | op1=%h (expect 22222222)", mux_op1);
        check(mux_op1 == 32'h2222_2222, "MEM forwarding priority failed");

        rd_mem = 5'd9; #1; // Only WB matches -> WB forwards!
        $display("FWD WB  | op1=%h (expect 33333333)", mux_op1);
        check(mux_op1 == 32'h3333_3333, "WB forwarding failed");

        // 5. x0 Protection (rd_ex = 0 and rs1 = 0 -> MUST NOT forward op_ex!)
        rs1 = 5'd0; rs2 = 5'd2; rd_ex = 5'd0; rd_mem = 5'd0; rd_wb = 5'd0; #1;
        $display("x0 GUARD| op1=%h (expect 00000000)", mux_op1);
        check(mux_op1 == 32'd0, "x0 falsely forwarded non-zero value!");

        // 6. Load-Use Hazard Stall (LW to x5 in EX, ADD reading x5 in ID -> stall=1!)
        load = 1'b1; rd_ex = 5'd5; rs1 = 5'd5; rs2 = 5'd2; #1;
        $display("STALL   | load=1 rd_ex=5 rs1=5 -> stall=%b (expect 1)", stall);
        check(stall == 1'b1 && mux_op1 == 32'd0, "Load-use stall failed!");
        
        // Normal SW x4, 222(x3) -> op1=30 (base x3), op2=222 (store_imm), mux_op_store1=40 (data x4)
        pla_opcode = 10'b0000010000; rs1 = 5'd3; rs2 = 5'd4; rd_ex = 5'd0; #1;
        check(mux_op1 == 32'd30 && mux_op2 == 32'd222 && mux_op_store1 == 32'd40, "STORE normal mux failed");

        // Forwarded SW x4, 222(x3) when x4 is in EX -> mux_op_store1 must get op_ex!
        rd_ex = 5'd4; #1;
        check(mux_op2 == 32'd222 && mux_op_store1 == 32'h1111_1111, "STORE EX-forwarding failed");
        rd_ex = 5'd0;

        if (errors > 0)
            $fatal(1, "op1_op2_sel testbench FAILED with %0d error(s)!", errors);
        else begin
            $display("--- ALL OP1_OP2_SEL TESTS PASSED (0 errors) ---");
            $finish;
        end
    end

endmodule