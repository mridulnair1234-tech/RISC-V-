`timescale 1ns/1ps

module imm_gen_tb;

    logic [31:0] insn, sum;
    logic [31:0] i_imm, u_imm, store_imm, branch_imm, jal_imm, jalr_imm;

    int errors = 0;

    imm_gen dut (.*);

    task automatic check(input bit cond,input string msg);
        assert (cond) else begin
            $fdisplay(32'h8000_0002, "ERROR: %s", msg);
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        sum = 32'd0;

        // 1. I-Immediate: +25 and -16 (sign-extension check)
        insn = {12'd25, 20'd0}; #1;
        $display("I-IMM (+)  | got=%0d (expect 25)", $signed(i_imm));
        check(i_imm == 32'd25, "Positive i_imm failed");

        insn = {12'hFF0, 20'd0}; #1; // -16
        $display("I-IMM (-)  | got=%0d (expect -16)", $signed(i_imm));
        check($signed(i_imm) == -32'sd16, "Negative i_imm sign-extension failed");

        // 2. U-Immediate: upper 20 bits kept, lower 12 bits zeroed
        insn = {20'hABCDE, 12'hFFF}; #1;
        $display("U-IMM      | got=%h (expect abcde000)", u_imm);
        check(u_imm == 32'hABCDE000, "u_imm failed");

        // 3. Store S-Immediate: -20 (12'hFEC -> [11:5]=7'b1111111, [4:0]=5'b01100)
        insn = {7'b1111111, 5'd0, 5'd0, 3'b010, 5'b01100, 7'b0100011}; #1;
        $display("S-IMM (-)  | got=%0d (expect -20)", $signed(store_imm));
        check($signed(store_imm) == -32'sd20, "Negative store_imm failed");

        // 4. Branch B-Immediate: check scrambled bit [11] (insn[7]=1 -> +2048) & negative -8
        insn = {1'b0, 6'b000000, 5'd0, 5'd0, 3'b000, 4'b0000, 1'b1, 7'b1100011}; #1;
        $display("B-IMM bit11| got=%0d (expect 2048)", branch_imm);
        check(branch_imm == 32'd2048, "branch_imm bit[11] (insn[7]) failed");

        insn = {1'b1, 6'b111111, 5'd2, 5'd1, 3'b000, 4'b1100, 1'b1, 7'b1100011}; #1; // -8
        $display("B-IMM (-)  | got=%0d (expect -8)", $signed(branch_imm));
        check($signed(branch_imm) == -32'sd8, "Negative branch_imm failed");

        // 5. JAL J-Immediate: check scrambled bit [11] (insn[20]=1 -> +2048) & negative -12
        insn = {1'b0, 10'b0, 1'b1, 8'b0, 5'd1, 7'b1101111}; #1;
        $display("J-IMM bit11| got=%0d (expect 2048)", jal_imm);
        check(jal_imm == 32'd2048, "jal_imm bit[11] (insn[20]) failed");

        insn = {1'b1, 6'b111111, 4'b1010, 1'b1, 8'hFF, 5'd1, 7'b1101111}; #1; // -12
        $display("J-IMM (-)  | got=%0d (expect -12)", $signed(jal_imm));
        check($signed(jal_imm) == -32'sd12, "Negative jal_imm failed");

        // 6. JALR Immediate: must clear LSB (bit 0) of sum
        sum = 32'h0000_0025; #1;
        $display("JALR-IMM   | sum=0x25 -> jalr_imm=0x%h (expect 0x24)", jalr_imm);
        check(jalr_imm == 32'h0000_0024, "jalr_imm failed to clear bit 0");

        if (errors > 0)
            $fatal(1, "imm_gen testbench FAILED with %0d error(s)!", errors);
        else begin
            $display("--- ALL IMM_GEN TESTS PASSED (0 errors) ---");
            $finish;
        end
    end

endmodule