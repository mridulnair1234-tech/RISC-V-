`timescale 1ns/1ps

module tb_riscv_top;

    logic        clk, rst;
    logic [31:0] imem_rdata, imem_addr;
    logic [31:0] dmem_rdata, dmem_wdata;
    logic [5:0]  dmem_addr;
    logic [3:0]  strb;
    logic [31:0] debug_wb_data;
    logic [4:0]  debug_wb_rd;

    logic [31:0] insn_mem [63:0];
    logic [31:0] dmem     [63:0];

    assign imem_rdata = insn_mem[imem_addr[7:2]];
    assign dmem_rdata = dmem[dmem_addr];

    always_ff @(posedge clk) begin
        if (strb[0]) dmem[dmem_addr][7:0]   <= dmem_wdata[7:0];
        if (strb[1]) dmem[dmem_addr][15:8]  <= dmem_wdata[15:8];
        if (strb[2]) dmem[dmem_addr][23:16] <= dmem_wdata[23:16];
        if (strb[3]) dmem[dmem_addr][31:24] <= dmem_wdata[31:24];
    end

    int errors = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    riscv_top dut (.*);

    task automatic check(input bit cond, input string msg);
        assert (cond) else begin
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        for (int i = 0; i < 64; i++) begin
            insn_mem[i] = 32'h0000_0013;
            dmem[i]     = 32'h0000_0000;
        end

        // PC=0:  ADDI x1, x0, 10         -> x1 = 10
        insn_mem[0]  = {12'd10, 5'd0, 3'b000, 5'd1, 7'b0010011};
        // PC=4:  ADDI x2, x0, 20         -> x2 = 20
        insn_mem[1]  = {12'd20, 5'd0, 3'b000, 5'd2, 7'b0010011};
        // PC=8:  ADD  x3, x1, x2         -> x3 = 30
        insn_mem[2]  = {7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011};
        // PC=12: SUB  x4, x3, x1         -> x4 = 20
        insn_mem[3]  = {7'b0100000, 5'd1, 5'd3, 3'b000, 5'd4, 7'b0110011};
        // PC=16: SW   x3, 8(x0)          -> mem[2] = 30
        insn_mem[4]  = {7'd0, 5'd3, 5'd0, 3'b010, 5'd8, 7'b0100011};
        // PC=20: LW   x5, 8(x0)          -> x5 = 30
        insn_mem[5]  = {12'd8, 5'd0, 3'b010, 5'd5, 7'b0000011};
        // PC=24: ADD  x6, x5, x2         -> x6 = 50 (Load-Use Stall!)
        insn_mem[6]  = {7'b0000000, 5'd2, 5'd5, 3'b000, 5'd6, 7'b0110011};
        // PC=28: BEQ  x4, x2, +12        -> Jumps to PC=40, flushes PC=32 & 36
        insn_mem[7]  = {1'b0, 6'd0, 5'd2, 5'd4, 3'b000, 4'b0110, 1'b0, 7'b1100011};
        // PC=32: ADDI x7, x0, 99         -> Flushed
        insn_mem[8]  = {12'd99, 5'd0, 3'b000, 5'd7, 7'b0010011};
        // PC=36: ADDI x7, x0, 88         -> Flushed
        insn_mem[9]  = {12'd88, 5'd0, 3'b000, 5'd7, 7'b0010011};
        // PC=40: JAL  x8, +8             -> x8 = 44, jumps to PC=48, flushes PC=44
        insn_mem[10] = {1'b0, 6'd0, 4'b0100, 1'b0, 8'd0, 5'd8, 7'b1101111};
        // PC=44: ADDI x7, x0, 77         -> Flushed
        insn_mem[11] = {12'd77, 5'd0, 3'b000, 5'd7, 7'b0010011};
        // PC=48: ADDI x9, x8, 6          -> x9 = 50
        insn_mem[12] = {12'd6, 5'd8, 3'b000, 5'd9, 7'b0010011};

        rst = 1;
        @(posedge clk); #1;
        @(negedge clk);
        rst = 0;

        repeat (25) begin
            @(posedge clk); #1;
            $display("PC=%2d | stall=%b | br=%b | jal=%b | WB: x%0d <= %0d",
                     imem_addr, dut.stall_id, dut.branch_taken_ex,
                     dut.ctrl_id.pla_opcode[6], debug_wb_rd, $signed(debug_wb_data));
        end

        check(dut.reg_p_wb[1] == 32'd10, "x1 wrong");
        check(dut.reg_p_wb[2] == 32'd20, "x2 wrong");
        check(dut.reg_p_wb[3] == 32'd30, "x3 forwarding ADD wrong");
        check(dut.reg_p_wb[4] == 32'd20, "x4 EX-forwarding SUB wrong");
        check(dut.reg_p_wb[5] == 32'd30, "x5 SW->LW wrong");
        check(dut.reg_p_wb[6] == 32'd50, "x6 Load-Use Stall ADD wrong");
        check(dut.reg_p_wb[7] == 32'd0,  "x7 Flush failed!");
        check(dut.reg_p_wb[8] == 32'd44, "x8 JAL return address wrong");
        check(dut.reg_p_wb[9] == 32'd50, "x9 post-JAL forwarding wrong");

        if (errors > 0)
            $fatal(1, "FULL CPU TEST FAILED with %0d error(s)!", errors);
        else begin
            $display("5-STAGE RISC-V CPU PASSED ALL PIPELINE TESTS! (0 errors)");
            $finish;
        end
    end

endmodule
