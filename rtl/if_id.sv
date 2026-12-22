module if_id (
    input  logic [31:0] insn_d,
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    output logic [31:0] insn_q
);
    always_ff @(posedge clk) begin
        if (rst)
            insn_q <= 32'h0000_0013; // NOP on reset
        else if (!stall)
            insn_q <= insn_d;        // Freeze during stall!
    end
endmodule