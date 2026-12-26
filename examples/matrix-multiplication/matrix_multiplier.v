// File        : matrix_multiplier.v
// Description : SIZE x SIZE signed matrix multiplier with one multiplier, valid/ready
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module matrix_multiplier #(
    parameter SIZE  = 4,    // 2 or more
    parameter WIDTH = 8
)(
    input  wire                                   clk,
    input  wire                                   rst,
    input  wire                                   valid_i,
    output wire                                   ready_o,
    input  wire signed [WIDTH-1:0]                data_i,
    output wire                                   valid_o,
    input  wire                                   ready_i,
    output wire signed [2*WIDTH+$clog2(SIZE)-1:0] result_o
);
    wire load;
    wire step;
    wire next_element;
    wire load_carry_out;
    wire inner_carry_out;
    wire element_carry_out;

    initial begin
        if (SIZE < 2) begin
            $display("matrix_multiplier: SIZE must be 2 or more");
            $finish;
        end
    end

    matrix_multiplier_controller matrixMultiplierController (
        .clk(clk),
        .rst(rst),
        .valid_i(valid_i),
        .ready_i(ready_i),
        .load_carry_out_i(load_carry_out),
        .inner_carry_out_i(inner_carry_out),
        .element_carry_out_i(element_carry_out),
        .ready_o(ready_o),
        .valid_o(valid_o),
        .load_o(load),
        .step_o(step),
        .next_element_o(next_element)
    );

    matrix_multiplier_datapath #(
        .SIZE(SIZE),
        .WIDTH(WIDTH)
    ) matrixMultiplierDatapath (
        .clk(clk),
        .rst(rst),
        .load_i(load),
        .step_i(step),
        .next_element_i(next_element),
        .data_i(data_i),
        .load_carry_out_o(load_carry_out),
        .inner_carry_out_o(inner_carry_out),
        .element_carry_out_o(element_carry_out),
        .result_o(result_o)
    );
endmodule
