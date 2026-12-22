`timescale 1ns / 1ps

module wb (
    input  logic [4:0]  rd,
    input  logic [31:0] data_in,
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] reg_p [31:0]
);

    always_ff @(posedge clk ) begin
        if (rst) begin
            for (int i = 0; i < 32; i++) begin
                reg_p[i] <= 32'b0;
            end
        end else if (rd != 5'b0) begin
            reg_p[rd] <= data_in;
        end
    end

endmodule