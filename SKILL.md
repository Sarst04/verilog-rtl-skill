---
name: verilog-rtl
description: Write, review, fix or debug synthesizable RTL in Verilog (IEEE 1364-2005). Use whenever the user asks for a hardware module, FSM, counter, FIFO, ALU, register file, bus interface or any .v design code, even if they don't say "synthesizable" or "RTL".
---

# Synthesizable Verilog RTL

## 1. Workflow
1. Establish clock, reset (sync/async, polarity), widths, latency, handshake protocol and target (FPGA/ASIC). Ask only if a gap changes the architecture; otherwise state the assumption. Default: one clock, synchronous active-high reset.
2. Write the modules.
3. Check them (section 8).
4. Deliver: assumptions briefly, then the complete modules, one per file.
5. SHOULD offer a companion testbench (`tb_<module_name>.v`).

## 2. Language
- Write Verilog-2005 only, in `.v` files. Follow the conventions of the user's existing code.
- NEVER use SystemVerilog syntax: `logic`, `always_ff`, `always_comb`, `always_latch`, `enum`, `typedef`, `interface`, `modport`, `unique case`, `priority case`.

## 3. Naming
| Item | Rule |
|---|---|
| Module, signal | `lower_snake_case` |
| Parameter, `localparam` | `ALL_CAPS` |
| Instance | module name in `camelCase` (`avr_decoder` → `avrDecoder`) |
| Multiple instances | add a number: `avrDecoder0`, `avrDecoder1` |
| Clock | starts with `clk`; main clock is `clk` |
| Reset | `rst`, synchronous active-high |
| Port suffix | `_i` input, `_o` output, `_io` bidirectional |
| Active-low | `_n`, before any port suffix (`write_enable_n_i`) |

Clock and reset ports take no direction suffix. Use readable names (`row`, `column`, `partial_product`, `multiply_done`), not `i`, `k`, `m`, `q`.

## 4. Declarations and ports
- Use ANSI port lists, with parameters for widths and depths.
- One signal per line, each with its own direction, type and width.
- Declare every signal and port explicitly as `wire` or `reg`. NEVER rely on implicit or default net types.
- Inputs are `input wire`. Outputs are `output wire` or `output reg`.
- `reg` is driven by `always` blocks. `wire` is driven by `assign` or a module output. NEVER drive a `reg` with `assign` or a `wire` with `always`.
- Declare signed signals as signed, in ports and internally (`input wire signed [WIDTH-1:0] a_i`).
- NEVER use forward references. Declare every signal before the line that uses it.
- NEVER declare `reg` or `wire` inside an unnamed `begin`...`end` block.

```verilog
module adder #(
    parameter WIDTH = 32
)(
    input  wire             clk,
    input  wire             rst,
    input  wire [WIDTH-1:0] a_i,
    input  wire [WIDTH-1:0] b_i,
    output reg  [WIDTH-1:0] sum_o
);
    always @(posedge clk) begin
        if (rst) begin
            sum_o <= {WIDTH{1'b0}};
        end else begin
            sum_o <= a_i + b_i;
        end
    end
endmodule
```

Use named connections in instances, with one port or parameter per line:

```verilog
avr_decoder avrDecoder (
    .instruction_i(instruction),
    .instruction_class_o(instruction_class)
);
```

## 5. Logic

### Blocks and drivers
- Sequential: `always @(posedge clk)`, nonblocking `<=` only.
- Combinational: `always @(*)`, blocking `=` only.
- A signal MUST have exactly one driver: one `always` block or one `assign`, never both.
- Give each register or combinational signal its own `always` block. Share one only between closely related signals, such as the two operand registers of a multiplier.
- Use `begin` and `end` for every `if`, `else`, `case` item (including `default`) and `always` block.

### Latches, constants and expressions
- Every `always @(*)` block first assigns a default to every signal it drives, even when all branches already assign it.
- Use `case` or `casez`, never `casex`.
- No magic values. Name every encoding, opcode, selector, case label and limit with `localparam`. Plain `0`/`1` for resets, flags and increments is fine.
- Size literals and make width conversions explicit.
- One unsigned operand makes the whole expression unsigned, and part-selects are always unsigned. Use `$signed` where needed.

```verilog
localparam [1:0] BOOTH_ADD      = 2'b01;
localparam [1:0] BOOTH_SUBTRACT = 2'b10;

always @(*) begin
    add_sub_result = partial_product;    // default first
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
```

### Loops and `generate`
- Use `for` loops only with constant bounds, so the hardware size is fixed at compile time.
- The loop variable is an `integer` in `always` blocks and a `genvar` in `generate`. These are the only exceptions to the `wire`/`reg` rule. Declare them before use, with readable names (`bit_index`, `lane`).
- Label every `generate` block with `begin : gen_<name>`.
- Inside a `generate` loop, use one instance name without a number. The block index tells the copies apart.

```verilog
module bit_reverser #(
    parameter WIDTH = 8
)(
    input  wire [WIDTH-1:0] data_i,
    output wire [WIDTH-1:0] data_o
);
    genvar bit_index;

    generate
        for (bit_index = 0; bit_index < WIDTH; bit_index = bit_index + 1) begin : gen_reverse
            assign data_o[bit_index] = data_i[WIDTH-1-bit_index];
        end
    endgenerate
endmodule
```

## 6. Architecture

### Organization
- Keep a signal's declaration, its driving logic and anything derived from it together. For example, a counter, its `always` block and its `carry_out` flag.
- When an FSM sequences a datapath (multiplier, divider, serial protocol), split into `<name>_datapath`, `<name>_controller` and a top module `<name>`. The controller holds only the FSM. The datapath holds registers, arithmetic and counters. They talk through control signals (`load`, `step`) and status signals (`carry_out`).
- Keep simple blocks (counter, FIFO, register file, ALU) in one module.

### FSMs
- Use three blocks: state register, next state, outputs.
- Name the states with `localparam`, and the state registers `present_state` and `next_state`.
- NEVER use `present_state` or `next_state` outside these blocks. If other logic depends on a state, set a `reg` flag in block 3.
- Moore outputs depend only on `present_state`. Use Mealy when a same-cycle response is needed, and note the combinational path.

```verilog
module handshake_controller (
    input  wire clk,
    input  wire rst,
    input  wire start_i,
    input  wire done_i,
    output reg  busy_o
);
    localparam IDLE = 1'b0;
    localparam BUSY = 1'b1;

    reg present_state;
    reg next_state;

    // 1. State register
    always @(posedge clk) begin
        if (rst) begin
            present_state <= IDLE;
        end else begin
            present_state <= next_state;
        end
    end

    // 2. Next state
    always @(*) begin
        next_state = present_state;    // default: hold
        case (present_state)
            IDLE: begin
                if (start_i) begin
                    next_state = BUSY;
                end
            end
            BUSY: begin
                if (done_i) begin
                    next_state = IDLE;
                end
            end
            default: begin    // recover from illegal states
                next_state = IDLE;
            end
        endcase
    end

    // 3. Outputs
    always @(*) begin
        busy_o = 1'b0;    // default first
        case (present_state)
            BUSY: begin
                busy_o = 1'b1;
            end
            default: begin
            end
        endcase
    end
endmodule
```

### Handshake (valid/ready)
- A transfer happens only on a rising clock edge where `valid` and `ready` are both high.
- The sender MUST NOT wait for `ready` before raising `valid`.
- Once `valid` is high, keep `valid` high and the data stable until the transfer.
- `ready` may depend on `valid`, but `valid` must not depend on `ready`. This avoids combinational loops.
- Hold `valid` low during reset.

```verilog
module stream_register #(
    parameter WIDTH = 32
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             valid_i,
    output wire             ready_o,
    input  wire [WIDTH-1:0] data_i,
    output reg              valid_o,
    input  wire             ready_i,
    output reg  [WIDTH-1:0] data_o
);
    assign ready_o = !valid_o || ready_i;    // empty, or being emptied

    always @(posedge clk) begin
        if (rst) begin
            valid_o <= 1'b0;
        end else if (ready_o) begin
            valid_o <= valid_i;
        end
    end

    always @(posedge clk) begin
        if (valid_i && ready_o) begin
            data_o <= data_i;
        end
    end
endmodule
```

## 7. Synthesis and hardware

### Complete code only
- NEVER write `// TODO`, `// placeholder`, `// implement later` or empty module bodies.
- Every module MUST be a complete, synthesizable implementation.

### Not allowed
- `$display`, `$finish`, `$monitor`, `#` delays and `initial`. The one exception is an `initial` block that only validates parameters, which may use `$display` and `$finish`. These constructs belong in testbenches.
- `fork`/`join`, `force`, gated clocks built from logic (use clock enables) and inferred latches unless requested.

### Hardware care
- Asynchronous reset, when requested: `always @(posedge clk or posedge rst)`, testing `rst` first.
- Depth 1: `$clog2(1)` is 0, which gives a broken address width. Force the width to at least 1 and check pointer wrap.
- Clock domain crossing: two-flop synchronizer for single bits; async FIFO or handshake for buses.
- RAM: use the vendor's inference template (synchronous read, no array reset) for block RAM.
- Note long combinational paths, wide multipliers and dividers, and suggest pipelining.

## 8. Verification
If tools are available, check with all source files:

```sh
verilator --lint-only -Wall --default-language 1364-2005 --top-module <top> *.v
iverilog -g2005 -Wall -s <top> -o /dev/null *.v
```

Fix warnings, or explain why one remains. Report only what was actually run.
