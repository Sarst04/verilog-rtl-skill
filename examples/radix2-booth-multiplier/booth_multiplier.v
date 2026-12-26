// File        : booth_multiplier.v
// Description : Signed radix-2 Booth multiplier, valid/ready, latency WIDTH+1 cycles
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module booth_multiplier #(
    parameter WIDTH = 16    // must be 2 or more
)(
    input  wire                      clk,
    input  wire                      rst,
    input  wire                      valid_i,
    output wire                      ready_o,
    input  wire signed [WIDTH-1:0]   multiplicand_i,
    input  wire signed [WIDTH-1:0]   multiplier_i,
    output wire                      valid_o,
    input  wire                      ready_i,
    output wire signed [2*WIDTH-1:0] product_o
);
    wire load;
    wire step;
    wire carry_out;

    initial begin
        if (WIDTH < 2) begin
            $display("booth_multiplier: WIDTH must be 2 or more");
            $finish;
        end
    end

    booth_multiplier_controller boothMultiplierController (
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

    booth_multiplier_datapath #(
        .WIDTH(WIDTH)
    ) boothMultiplierDatapath (
        .clk(clk),
        .rst(rst),
        .load_i(load),
        .step_i(step),
        .multiplicand_i(multiplicand_i),
        .multiplier_i(multiplier_i),
        .carry_out_o(carry_out),
        .product_o(product_o)
    );
endmodule
