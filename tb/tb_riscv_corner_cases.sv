`timescale 1ns/1ps

module tb_riscv_corner_cases;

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

    task automatic check(bit cond, string msg);
        assert (cond) else begin
            $error("%s", msg);
            errors++;
        end
    endtask

    initial begin
        for (int i = 0; i < 64; i++) begin
            insn_mem[i] = 32'h0000_0013; // Default NOPs
            dmem[i]     = 32'h0000_0000;
        end

        // --- 1. LUI & AUIPC ---
        // [0] PC=0:  LUI   x1, 0xABCDE       -> x1 = 0xABCDE000
        insn_mem[0]  = {20'hABCDE, 5'd1, 7'b0110111};
        // [1] PC=4:  AUIPC x2, 0x00001       -> x2 = 4 + 0x1000 = 0x00001004
        insn_mem[1]  = {20'h00001, 5'd2, 7'b0010111};

        // --- 2. x0 Write + Immediate Read-After-Write Trap ---
        // [2] PC=8:  ADDI  x0, x0, 99        -> tries to write 99 into x0
        insn_mem[2]  = {12'd99, 5'd0, 3'b000, 5'd0, 7'b0010011};
        // [3] PC=12: ADD   x3, x0, x2        -> MUST NOT forward 99! x3 = 0 + 0x1004 = 0x00001004
        insn_mem[3]  = {7'b0000000, 5'd2, 5'd0, 3'b000, 5'd3, 7'b0110011};

        // --- 3. Triple-Stage Forwarding Priority (EX=33 vs MEM=22 vs WB=11 on x4) ---
        // [4] PC=16: ADDI  x4, x0, 11
        insn_mem[4]  = {12'd11, 5'd0, 3'b000, 5'd4, 7'b0010011};
        // [5] PC=20: ADDI  x4, x0, 22
        insn_mem[5]  = {12'd22, 5'd0, 3'b000, 5'd4, 7'b0010011};
        // [6] PC=24: ADDI  x4, x0, 33
        insn_mem[6]  = {12'd33, 5'd0, 3'b000, 5'd4, 7'b0010011};
        // [7] PC=28: ADDI  x5, x4, 7         -> EX (33) must win! x5 = 33 + 7 = 40
        insn_mem[7]  = {12'd7, 5'd4, 3'b000, 5'd5, 7'b0010011};

        // --- 4. Sub-Word Byte Store (SB) + Signed LB vs Unsigned LBU ---
        // [8] PC=32: ADDI  x6, x0, -128      -> x6 = 0xFFFFFF80
        insn_mem[8]  = {12'hF80, 5'd0, 3'b000, 5'd6, 7'b0010011};
        // [9] PC=36: SB    x6, 19(x0)        -> writes 0x80 into byte 3 of mem[4] (addr 19)
        insn_mem[9]  = {7'd0, 5'd6, 5'd0, 3'b000, 5'd19, 7'b0100011};
        // [10] PC=40: LB   x7, 19(x0)        -> sign-extended: x7 = -128 (0xFFFFFF80)
        insn_mem[10] = {12'd19, 5'd0, 3'b000, 5'd7, 7'b0000011};
        // [11] PC=44: LBU  x8, 19(x0)        -> zero-extended: x8 = +128 (0x00000080)
        insn_mem[11] = {12'd19, 5'd0, 3'b100, 5'd8, 7'b0000011};

        // --- 5. Arithmetic Right Shift (SRAI) + Signed SLTI vs Unsigned SLTIU ---
        // [12] PC=48: SRAI  x9, x7, 2        -> -128 >>> 2 = -32 (0xFFFFFFE0)
        insn_mem[12] = {7'b0100000, 5'd2, 5'd7, 3'b101, 5'd9, 7'b0010011};
        // [13] PC=52: SLTI  x10, x9, 5       -> signed (-32 < 5) = 1
        insn_mem[13] = {12'd5, 5'd9, 3'b010, 5'd10, 7'b0010011};
        // [14] PC=56: SLTIU x11, x9, 5       -> unsigned (0xFFFFFFE0 < 5) = 0
        insn_mem[14] = {12'd5, 5'd9, 3'b011, 5'd11, 7'b0010011};

        // --- 6. JALR with Odd Target (73 + 4 = 77 -> masked to PC=76) + 2-Stage Flush ---
        // [15] PC=60: ADDI  x12, x0, 73
        insn_mem[15] = {12'd73, 5'd0, 3'b000, 5'd12, 7'b0010011};
        // [16] PC=64: JALR  x13, 4(x12)      -> x13 = 68 (PC+4), jumps to 76, flushes 68 & 72!
        insn_mem[16] = {12'd4, 5'd12, 3'b000, 5'd13, 7'b1100111};
        // [17] PC=68: ADDI  x14, x0, 111     -> WRONG PATH (must flush!)
        insn_mem[17] = {12'd111, 5'd0, 3'b000, 5'd14, 7'b0010011};
        // [18] PC=72: ADDI  x14, x0, 222     -> WRONG PATH (must flush!)
        insn_mem[18] = {12'd222, 5'd0, 3'b000, 5'd14, 7'b0010011};

        // --- 7. BNE in EX vs Wrong-Path JAL in ID + Back-to-Back LW -> SW Stall ---
        // [19] PC=76: BNE   x13, x0, +12     -> 68 != 0 TAKEN! Jumps to PC=88, kills JAL at PC=80!
        insn_mem[19] = {1'b0, 6'd0, 5'd0, 5'd13, 3'b001, 4'b0110, 1'b0, 7'b1100011};
        // [20] PC=80: JAL   x14, +16         -> WRONG-PATH JAL IN ID! Must be killed by BNE!
        insn_mem[20] = {1'b0, 6'd0, 4'b1000, 1'b0, 8'd0, 5'd14, 7'b1101111};
        // [21] PC=84: ADDI  x14, x0, 333     -> WRONG PATH (must flush!)
        insn_mem[21] = {12'd333, 5'd0, 3'b000, 5'd14, 7'b0010011};
        // [22] PC=88: LW    x15, 16(x0)      -> loads mem[4] = 0x80000000
        insn_mem[22] = {12'd16, 5'd0, 3'b010, 5'd15, 7'b0000011};
        // [23] PC=92: SW    x15, 24(x0)      -> LOAD-TO-STORE STALL on x15! Writes mem[6] = 0x80000000
        insn_mem[23] = {7'd0, 5'd15, 5'd0, 3'b010, 5'd24, 7'b0100011};
        // [24] PC=96: LW    x16, 24(x0)      -> reads back mem[6] -> x16 = 0x80000000
        insn_mem[24] = {12'd24, 5'd0, 3'b010, 5'd16, 7'b0000011};

        // Reset pulse
        rst = 1;
        @(posedge clk); #1;
        @(negedge clk);
        rst = 0;

        // Run 40 cycles for all 25 instructions + stalls/flushes to retire
        repeat (40) begin
            @(posedge clk); #1;
            $display("PC=%3d | stall=%b | br=%b | jalr=%b | jal=%b | WB: x%0d <= 0x%08h",
                     dut.u_if.pc, dut.stall_id, dut.branch_taken_ex,
                     dut.alu_ops_ex.jalr, dut.ctrl_id.pla_opcode[6],
                     debug_wb_rd, debug_wb_data);
        end

        // --- Verify All Corner-Case Results ---
        $display("\n--- CORNER-CASE REGISTER CHECK ---");
        check(dut.reg_p_wb[0]  == 32'h0000_0000, "x0 modified!");
        check(dut.reg_p_wb[1]  == 32'hABCD_E000, "x1 LUI failed");
        check(dut.reg_p_wb[2]  == 32'h0000_1004, "x2 AUIPC PC-relative failed");
        check(dut.reg_p_wb[3]  == 32'h0000_1004, "x3 falsely forwarded non-zero x0!");
        check(dut.reg_p_wb[4]  == 32'd33,        "x4 final WAW value wrong");
        check(dut.reg_p_wb[5]  == 32'd40,        "x5 EX>MEM>WB 3-way priority failed");
        check(dut.reg_p_wb[7]  == 32'hFFFF_FF80, "x7 SB->LB sign-extension failed");
        check(dut.reg_p_wb[8]  == 32'h0000_0080, "x8 SB->LBU zero-extension failed");
        check(dut.reg_p_wb[9]  == 32'hFFFF_FFE0, "x9 SRAI negative shift failed");
        check(dut.reg_p_wb[10] == 32'd1,         "x10 signed SLTI failed");
        check(dut.reg_p_wb[11] == 32'd0,         "x11 unsigned SLTIU failed");
        check(dut.reg_p_wb[13] == 32'd68,        "x13 JALR link address (PC+4) failed");
        check(dut.reg_p_wb[14] == 32'd0,         "x14 Wrong-path flush (JALR or BNE vs JAL) failed!");
        check(dut.reg_p_wb[15] == 32'h8000_0000, "x15 full-word LW after SB byte-3 failed");
        check(dut.reg_p_wb[16] == 32'h8000_0000, "x16 back-to-back LW->SW stall/forwarding failed");

        if (errors > 0)
            $fatal(1, "CORNER-CASE TEST FAILED with %0d error(s)!", errors);
        else begin
            $display("\n=========================================================");
            $display("  ALL 7 PIPELINE CORNER CASES PASSED WITH 0 ERRORS!!");
            $display("=========================================================");
            $finish;
        end
    end

endmodule
