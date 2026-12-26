// File        : restoring_divider_datapath.v
// Description : Unsigned restoring divider datapath
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module restoring_divider_datapath #(
    parameter WIDTH = 16    // must be 2 or more
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             load_i,
    input  wire             step_i,
    input  wire [WIDTH-1:0] dividend_i,
    input  wire [WIDTH-1:0] divisor_i,
    output wire             carry_out_o,
    output wire [WIDTH-1:0] quotient_o,
    output wire [WIDTH-1:0] remainder_o,
    output reg              divide_by_zero_o
);
    localparam                   COUNT_WIDTH = $clog2(WIDTH);
    localparam integer           LAST_COUNT  = WIDTH - 1;
    localparam [COUNT_WIDTH-1:0] LAST_STEP   = LAST_COUNT[COUNT_WIDTH-1:0];

    // Step counter
    reg [COUNT_WIDTH-1:0] step_count;

    assign carry_out_o = (step_count == LAST_STEP);

    always @(posedge clk) begin
        if (rst) begin
            step_count <= {COUNT_WIDTH{1'b0}};
        end else if (load_i) begin
            step_count <= {COUNT_WIDTH{1'b0}};
        end else if (step_i) begin
            step_count <= step_count + 1'b1;
        end
    end

    // Operand, quotient and remainder registers
    reg  [WIDTH-1:0] divisor_reg;
    reg  [WIDTH-1:0] quotient_reg;    // starts as the dividend
    reg  [WIDTH-1:0] remainder_reg;
    wire [WIDTH:0]   shifted_remainder;
    wire [WIDTH:0]   difference;
    wire             borrow;

    assign shifted_remainder = {remainder_reg, quotient_reg[WIDTH-1]};
    assign difference        = shifted_remainder - {1'b0, divisor_reg};
    assign borrow            = difference[WIDTH];

    always @(posedge clk) begin
        if (rst) begin
            divisor_reg <= {WIDTH{1'b0}};
        end else if (load_i) begin
            divisor_reg <= divisor_i;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            quotient_reg <= {WIDTH{1'b0}};
        end else if (load_i) begin
            quotient_reg <= dividend_i;
        end else if (step_i) begin
            quotient_reg <= {quotient_reg[WIDTH-2:0], !borrow};
        end
    end

    // Restore by keeping the shifted value when the subtraction borrows
    always @(posedge clk) begin
        if (rst) begin
            remainder_reg <= {WIDTH{1'b0}};
        end else if (load_i) begin
            remainder_reg <= {WIDTH{1'b0}};
        end else if (step_i) begin
            if (borrow) begin
                remainder_reg <= shifted_remainder[WIDTH-1:0];
            end else begin
                remainder_reg <= difference[WIDTH-1:0];
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            divide_by_zero_o <= 1'b0;
        end else if (load_i) begin
            divide_by_zero_o <= (divisor_i == {WIDTH{1'b0}});
        end
    end

    assign quotient_o  = quotient_reg;
    assign remainder_o = remainder_reg;
endmodule
