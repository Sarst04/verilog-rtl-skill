# Verilog RTL Skill

An AI agent skill for writing, reviewing, fixing, and debugging synthesizable Verilog-2005 RTL.

The skill provides consistent coding conventions, synthesis-aware design practices, architectural guidelines for hardware development.

## Features

- **Verilog-2005 Compliance:** Strict IEEE 1364-2005 syntax; no accidental SystemVerilog constructs.
- **Consistent Coding Style:** Naming conventions, explicit declarations, signal types, and structured RTL.
- **Synthesis-Aware Design:** Guidelines for synthesizable logic, clocking, resets, memories, and hardware implementation.
- **FSM Design:** Structured state-machine implementation with separate state, next-state, and output logic.
- **Datapath Architecture:** Separation of controllers and datapaths for complex sequential designs.
- **Handshake Protocols:** Correct valid/ready behavior and backpressure handling.
- **Parameterized RTL:** Width and depth considerations, including boundary conditions.
- **RTL Verification:** Linting with Verilator and Icarus Verilog.

## Installation

<!-- ### Using skills.sh

```bash
npx skills add sarst04/verilog-rtl-skill
``` -->

### Manual Installation

Clone the repository:

```bash
git clone https://github.com/sarst04/verilog-rtl-skill.git
```

Install or copy the skill into the appropriate skills directory of your AI coding agent.

## Usage

Once installed, the skill is intended to activate automatically when working on synthesizable Verilog RTL.

## License

This project is licensed under the [Apache License 2.0](LICENSE).

## Author

**Sayyid Amirreza Sayyid Torabi**

- gmail: [sayyidtorabi@gmail.com](sayyidtorabi@gmail.com)
- GitHub: [@sarst04](https://github.com/sarst04)
- LinkedIn: [linkedin.com/in/sarst04](https://linkedin.com/in/sarst04)