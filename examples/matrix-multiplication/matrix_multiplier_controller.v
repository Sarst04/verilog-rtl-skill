// File        : matrix_multiplier_controller.v
// Description : Load, calculate and output sequencing
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module matrix_multiplier_controller (
    input  wire clk,
    input  wire rst,
    input  wire valid_i,
    input  wire ready_i,
    input  wire load_carry_out_i,
    input  wire inner_carry_out_i,
    input  wire element_carry_out_i,
    output reg  ready_o,
    output reg  valid_o,
    output reg  load_o,
    output reg  step_o,
    output reg  next_element_o
);
    localparam [1:0] LOAD      = 2'd0;
    localparam [1:0] CALCULATE = 2'd1;
    localparam [1:0] DRAIN     = 2'd2;
    localparam [1:0] OUTPUT    = 2'd3;

    reg [1:0] present_state;
    reg [1:0] next_state;

    always @(posedge clk) begin
        if (rst) begin
            present_state <= LOAD;
        end else begin
            present_state <= next_state;
        end
    end

    always @(*) begin
        next_state = present_state;
        case (present_state)
            LOAD: begin
                if (valid_i && load_carry_out_i) begin
                    next_state = CALCULATE;
                end
            end
            CALCULATE: begin
                if (inner_carry_out_i) begin
                    next_state = DRAIN;
                end
            end
            DRAIN: begin
                next_state = OUTPUT;
            end
            OUTPUT: begin
                if (ready_i) begin
                    if (element_carry_out_i) begin
                        next_state = LOAD;
                    end else begin
                        next_state = CALCULATE;
                    end
                end
            end
            default: begin
                next_state = LOAD;
            end
        endcase
    end

    always @(*) begin
        ready_o        = 1'b0;
        valid_o        = 1'b0;
        load_o         = 1'b0;
        step_o         = 1'b0;
        next_element_o = 1'b0;
        case (present_state)
            LOAD: begin
                ready_o = 1'b1;
                load_o  = valid_i;
            end
            CALCULATE: begin
                step_o = 1'b1;
            end
            OUTPUT: begin
                valid_o        = 1'b1;
                next_element_o = ready_i;
            end
            default: begin
            end
        endcase
    end
endmodule
