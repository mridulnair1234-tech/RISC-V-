`timescale 1ns/1ps

module IF_tb;

    logic [31:0] insn_mem [63:0];
    logic [31:0] imem_rdata, pc, pc1, insn_mux, auipc;
    logic        jal, jalr, branch, clk, rst, stall;
    logic [31:0] jal_imm, branch_imm, jalr_imm, u_imm;

    localparam logic [31:0] NOP = 32'h0000_0013;

    assign imem_rdata = insn_mem[pc[7:2]];

    initial clk = 0;
    always #5 clk = ~clk;

    IF dut (.*);

    initial begin
        for (int i = 0; i < 64; i++) insn_mem[i] = 32'hA000_0000 + i;

        rst = 1; stall = 0;
        jal = 0; jalr = 0; branch = 0;
        jal_imm = 0; branch_imm = 0; jalr_imm = 0; u_imm = 32'h0000_1000;

        @(posedge clk); #1;
        assert (pc == 32'd0) else $error("Reset failed! PC = %0d", pc);

        @(negedge clk); rst = 0; #1;

        repeat (3) begin
            @(posedge clk); #1;
        end

        // Taken Branch
        @(negedge clk); branch = 1; branch_imm = 32'd16; #1;
        assert (insn_mux == NOP) else $error("Branch flush failed!");
        @(posedge clk); #1;
        assert (pc == 32'd20) else $error("Branch target PC wrong: %0d", pc);
        @(negedge clk); branch = 0; #1;
        assert (insn_mux == insn_mem[pc[7:2]]) else $error("Branch fetch wrong!");

        // JAL Jump
        @(negedge clk); jal = 1; jal_imm = 32'd12; #1;
        assert (insn_mux == NOP) else $error("JAL flush failed!");
        @(posedge clk); #1;
        assert (pc == 32'd32) else $error("JAL target PC wrong: %0d", pc);
        @(negedge clk); jal = 0; #1;
        assert (insn_mux == insn_mem[pc[7:2]]) else $error("JAL fetch wrong!");

        // JALR Jump
        @(negedge clk); jalr = 1; jalr_imm = 32'd24; #1;
        assert (insn_mux == NOP) else $error("JALR flush failed!");
        @(posedge clk); #1;
        assert (pc == 32'd24) else $error("JALR target PC wrong: %0d", pc);
        @(negedge clk); jalr = 0; #1;
        assert (insn_mux == insn_mem[pc[7:2]]) else $error("JALR fetch wrong!");

        // Stall Freeze Check
        @(negedge clk); stall = 1;
        @(posedge clk); #1;
        assert (pc == 32'd24) else $error("Stall freeze failed! PC = %0d", pc);
        @(negedge clk); stall = 0;

        // Mid-run Reset
        @(negedge clk); rst = 1;
        @(posedge clk); #1;
        assert (pc == 32'd0) else $error("Mid-reset failed! PC = %0d", pc);

        $display("--- All IF Stage Tests Passed (0 errors) ---");
        $finish;
    end

endmodule
