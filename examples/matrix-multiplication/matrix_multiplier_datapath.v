// File        : matrix_multiplier_datapath.v
// Description : Matrix storage, address counters and one multiply-accumulate
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module matrix_multiplier_datapath #(
    parameter SIZE  = 4,    // SIZE x SIZE matrices, 2 or more
    parameter WIDTH = 8     // signed element width
)(
    input  wire                                   clk,
    input  wire                                   rst,
    input  wire                                   load_i,
    input  wire                                   step_i,
    input  wire                                   next_element_i,
    input  wire signed [WIDTH-1:0]                data_i,
    output wire                                   load_carry_out_o,
    output wire                                   inner_carry_out_o,
    output wire                                   element_carry_out_o,
    output wire signed [2*WIDTH+$clog2(SIZE)-1:0] result_o
);
    localparam ELEMENTS      = SIZE * SIZE;    // constant, no hardware
    localparam INDEX_WIDTH   = $clog2(SIZE);
    localparam ADDRESS_WIDTH = $clog2(ELEMENTS);
    localparam PRODUCT_WIDTH = 2 * WIDTH;
    localparam RESULT_WIDTH  = PRODUCT_WIDTH + INDEX_WIDTH;

    localparam integer LAST_INDEX_VALUE    = SIZE - 1;
    localparam integer LAST_ADDRESS_VALUE  = ELEMENTS - 1;
    localparam integer LAST_ROW_BASE_VALUE = ELEMENTS - SIZE;
    localparam integer ROW_STEP_VALUE      = SIZE;

    localparam [INDEX_WIDTH-1:0]   LAST_INDEX    = LAST_INDEX_VALUE[INDEX_WIDTH-1:0];
    localparam [ADDRESS_WIDTH-1:0] LAST_ADDRESS  = LAST_ADDRESS_VALUE[ADDRESS_WIDTH-1:0];
    localparam [ADDRESS_WIDTH-1:0] LAST_ROW_BASE = LAST_ROW_BASE_VALUE[ADDRESS_WIDTH-1:0];
    localparam [ADDRESS_WIDTH-1:0] ROW_STEP      = ROW_STEP_VALUE[ADDRESS_WIDTH-1:0];

    // Load address: all of A, then all of B
    reg [ADDRESS_WIDTH-1:0] load_address;
    reg                     loading_b;

    always @(posedge clk) begin
        if (rst) begin
            load_address <= {ADDRESS_WIDTH{1'b0}};
        end else if (load_i) begin
            if (load_address == LAST_ADDRESS) begin
                load_address <= {ADDRESS_WIDTH{1'b0}};
            end else begin
                load_address <= load_address + 1'b1;
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            loading_b <= 1'b0;
        end else if (load_i && (load_address == LAST_ADDRESS)) begin
            loading_b <= !loading_b;
        end
    end

    assign load_carry_out_o = loading_b && (load_address == LAST_ADDRESS);

    // Inner (dot product) index
    reg [INDEX_WIDTH-1:0] inner_index;

    assign inner_carry_out_o = (inner_index == LAST_INDEX);

    always @(posedge clk) begin
        if (rst) begin
            inner_index <= {INDEX_WIDTH{1'b0}};
        end else if (step_i) begin
            if (inner_carry_out_o) begin
                inner_index <= {INDEX_WIDTH{1'b0}};
            end else begin
                inner_index <= inner_index + 1'b1;
            end
        end
    end

    // Result position: column, and row * SIZE
    reg [INDEX_WIDTH-1:0]   column_index;
    reg [ADDRESS_WIDTH-1:0] row_base;

    assign element_carry_out_o = (column_index == LAST_INDEX) && (row_base == LAST_ROW_BASE);

    always @(posedge clk) begin
        if (rst) begin
            column_index <= {INDEX_WIDTH{1'b0}};
        end else if (next_element_i) begin
            if (column_index == LAST_INDEX) begin
                column_index <= {INDEX_WIDTH{1'b0}};
            end else begin
                column_index <= column_index + 1'b1;
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            row_base <= {ADDRESS_WIDTH{1'b0}};
        end else if (next_element_i && (column_index == LAST_INDEX)) begin
            if (row_base == LAST_ROW_BASE) begin
                row_base <= {ADDRESS_WIDTH{1'b0}};
            end else begin
                row_base <= row_base + ROW_STEP;
            end
        end
    end

    // Read addresses
    wire [ADDRESS_WIDTH-1:0] a_address;
    reg  [ADDRESS_WIDTH-1:0] b_offset;    // inner_index * SIZE
    wire [ADDRESS_WIDTH-1:0] b_address;

    always @(posedge clk) begin
        if (rst) begin
            b_offset <= {ADDRESS_WIDTH{1'b0}};
        end else if (step_i) begin
            if (inner_carry_out_o) begin
                b_offset <= {ADDRESS_WIDTH{1'b0}};
            end else begin
                b_offset <= b_offset + ROW_STEP;
            end
        end
    end

    assign a_address = row_base + {{(ADDRESS_WIDTH-INDEX_WIDTH){1'b0}}, inner_index};
    assign b_address = b_offset + {{(ADDRESS_WIDTH-INDEX_WIDTH){1'b0}}, column_index};

    // Matrix memories: synchronous read, no reset
    reg signed [WIDTH-1:0] matrix_a [0:ELEMENTS-1];
    reg signed [WIDTH-1:0] matrix_b [0:ELEMENTS-1];
    reg signed [WIDTH-1:0] operand_a;
    reg signed [WIDTH-1:0] operand_b;

    always @(posedge clk) begin
        if (load_i && !loading_b) begin
            matrix_a[load_address] <= data_i;
        end
        if (step_i) begin
            operand_a <= matrix_a[a_address];
        end
    end

    always @(posedge clk) begin
        if (load_i && loading_b) begin
            matrix_b[load_address] <= data_i;
        end
        if (step_i) begin
            operand_b <= matrix_b[b_address];
        end
    end

    // The single multiplier
    wire signed [PRODUCT_WIDTH-1:0] product;
    reg                             product_valid;
    reg  signed [RESULT_WIDTH-1:0]  accumulator;

    assign product = operand_a * operand_b;

    always @(posedge clk) begin
        if (rst) begin
            product_valid <= 1'b0;
        end else begin
            product_valid <= step_i;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            accumulator <= {RESULT_WIDTH{1'b0}};
        end else if (load_i || next_element_i) begin
            accumulator <= {RESULT_WIDTH{1'b0}};
        end else if (product_valid) begin
            accumulator <= accumulator
                         + $signed({{INDEX_WIDTH{product[PRODUCT_WIDTH-1]}}, product});
        end
    end

    assign result_o = accumulator;
endmodule
