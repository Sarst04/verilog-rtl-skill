// File        : restoring_divider.v
// Description : Unsigned restoring divider, valid/ready, latency WIDTH+1 cycles
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module restoring_divider #(
    parameter WIDTH = 16    // must be 2 or more
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             valid_i,
    output wire             ready_o,
    input  wire [WIDTH-1:0] dividend_i,
    input  wire [WIDTH-1:0] divisor_i,
    output wire             valid_o,
    input  wire             ready_i,
    output wire [WIDTH-1:0] quotient_o,
    output wire [WIDTH-1:0] remainder_o,
    output wire             divide_by_zero_o
);
    wire load;
    wire step;
    wire carry_out;

    initial begin
        if (WIDTH < 2) begin
            $display("restoring_divider: WIDTH must be 2 or more");
            $finish;
        end
    end

    restoring_divider_controller restoringDividerController (
        .clk(clk),
        .rst(rst),
        .valid_i(valid_i),
        .ready_i(ready_i),
        .carry_out_i(carry_out),
        .ready_o(ready_o),
        .valid_o(valid_o),
        .load_o(load),
        .step_o(step)
    );

    restoring_divider_datapath #(
        .WIDTH(WIDTH)
    ) restoringDividerDatapath (
        .clk(clk),
        .rst(rst),
        .load_i(load),
        .step_i(step),
        .dividend_i(dividend_i),
        .divisor_i(divisor_i),
        .carry_out_o(carry_out),
        .quotient_o(quotient_o),
        .remainder_o(remainder_o),
        .divide_by_zero_o(divide_by_zero_o)
    );
endmodule
