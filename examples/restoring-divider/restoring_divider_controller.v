// File        : restoring_divider_controller.v
// Description : Restoring divider controller
// Author      : Sayyid Amirreza Sayyid Torabi <sayyidtorabi@gmail.com>

module restoring_divider_controller (
    input  wire clk,
    input  wire rst,
    input  wire valid_i,
    input  wire ready_i,
    input  wire carry_out_i,
    output reg  ready_o,
    output reg  valid_o,
    output reg  load_o,
    output reg  step_o
);
    localparam [1:0] IDLE      = 2'd0;
    localparam [1:0] CALCULATE = 2'd1;
    localparam [1:0] DONE      = 2'd2;

    reg [1:0] present_state;
    reg [1:0] next_state;

    always @(posedge clk) begin
        if (rst) begin
            present_state <= IDLE;
        end else begin
            present_state <= next_state;
        end
    end

    always @(*) begin
        next_state = present_state;
        case (present_state)
            IDLE: begin
                if (valid_i) begin
                    next_state = CALCULATE;
                end
            end
            CALCULATE: begin
                if (carry_out_i) begin
                    next_state = DONE;
                end
            end
            DONE: begin
                if (ready_i) begin
                    next_state = IDLE;
                end
            end
            default: begin
                next_state = IDLE;
            end
        endcase
    end

    always @(*) begin
        ready_o = 1'b0;
        valid_o = 1'b0;
        load_o  = 1'b0;
        step_o  = 1'b0;
        case (present_state)
            IDLE: begin
                ready_o = 1'b1;
                load_o  = valid_i;    // Mealy: capture on the accepting edge
            end
            CALCULATE: begin
                step_o = 1'b1;
            end
            DONE: begin
                valid_o = 1'b1;
            end
            default: begin
            end
        endcase
    end
endmodule
