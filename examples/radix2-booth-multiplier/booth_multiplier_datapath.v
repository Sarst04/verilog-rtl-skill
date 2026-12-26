// File        : booth_multiplier_datapath.v
// Description : Radix-2 Booth datapath
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module booth_multiplier_datapath #(
    parameter WIDTH = 16    // must be 2 or more
)(
    input  wire                      clk,
    input  wire                      rst,
    input  wire                      load_i,
    input  wire                      step_i,
    input  wire signed [WIDTH-1:0]   multiplicand_i,
    input  wire signed [WIDTH-1:0]   multiplier_i,
    output wire                      carry_out_o,
    output wire signed [2*WIDTH-1:0] product_o
);
    localparam [1:0] BOOTH_ADD      = 2'b01;
    localparam [1:0] BOOTH_SUBTRACT = 2'b10;

    localparam                   COUNT_WIDTH = $clog2(WIDTH);
    localparam integer           LAST_COUNT  = WIDTH - 1;
    localparam [COUNT_WIDTH-1:0] LAST_STEP   = LAST_COUNT[COUNT_WIDTH-1:0];

    // Step counter
    reg [COUNT_WIDTH-1:0] step_count;

    always @(posedge clk) begin
        if (rst) begin
            step_count <= {COUNT_WIDTH{1'b0}};
        end else if (load_i) begin
            step_count <= {COUNT_WIDTH{1'b0}};
        end else if (step_i) begin
            step_count <= step_count + 1'b1;
        end
    end

    assign carry_out_o = (step_count == LAST_STEP);

    // Operand and product registers
    reg signed [WIDTH-1:0] multiplicand_reg;
    reg        [WIDTH-1:0] multiplier_reg;
    reg signed [WIDTH:0]   partial_product;    // one guard bit
    reg                    previous_bit;
    reg signed [WIDTH:0]   add_sub_result;

    always @(posedge clk) begin
        if (rst) begin
            multiplicand_reg <= {WIDTH{1'b0}};
        end else if (load_i) begin
            multiplicand_reg <= multiplicand_i;
        end
    end

    always @(*) begin
        add_sub_result = partial_product;
        case ({multiplier_reg[0], previous_bit})
            BOOTH_ADD: begin
                add_sub_result = partial_product + multiplicand_reg;
            end
            BOOTH_SUBTRACT: begin
                add_sub_result = partial_product - multiplicand_reg;
            end
            default: begin
                add_sub_result = partial_product;
            end
        endcase
    end

    // Arithmetic right shift of {add_sub_result, multiplier_reg, previous_bit}
    always @(posedge clk) begin
        if (rst) begin
            partial_product <= {(WIDTH+1){1'b0}};
        end else if (load_i) begin
            partial_product <= {(WIDTH+1){1'b0}};
        end else if (step_i) begin
            partial_product <= {add_sub_result[WIDTH], add_sub_result[WIDTH:1]};
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            multiplier_reg <= {WIDTH{1'b0}};
        end else if (load_i) begin
            multiplier_reg <= multiplier_i;
        end else if (step_i) begin
            multiplier_reg <= {add_sub_result[0], multiplier_reg[WIDTH-1:1]};
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            previous_bit <= 1'b0;
        end else if (load_i) begin
            previous_bit <= 1'b0;
        end else if (step_i) begin
            previous_bit <= multiplier_reg[0];
        end
    end

    assign product_o = {partial_product[WIDTH-1:0], multiplier_reg};
endmodule
