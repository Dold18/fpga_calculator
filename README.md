# FPGA calculator · SystemVerilog on Spartan-7

[**Watch hardware demo (MP4, 2:17)**](docs/hardware-demo.mp4) · [Design report (PDF, 119 pages)](docs/design-report.pdf) · [RTL](rtl/) · [Verification](#verification) · [Board setup](docs/hardware.md)

I built a four-function calculator on a RealDigital Boolean Board. A six-state controller turns individual keypad events into arithmetic operations, stores signed results and drives a four-digit display. The entire input-to-display path runs in FPGA logic.

[![Watch the demo of the wired 4×4 keypad and Spartan-7 board showing zero](docs/prototype.png)](docs/hardware-demo.mp4)

[Download the complete demonstration video](https://github.com/Dold18/fpga_calculator/raw/refs/heads/main/docs/hardware-demo.mp4).

## Engineering decisions

- **Catching overflow before truncation.** An 11-bit signed register holds the displayed result. The [ALU](rtl/alu.sv) checks a 22-bit intermediate first. For example, 999 × 999 would wrap to 625 in 11 bits, an apparently valid answer. The wide comparison catches it and reports an error.
- **One event per physical press.** The [scanner](rtl/calculator_keypad.sv) synchronizes column inputs, rejects ambiguous frames and requires 20 matching scans. After accepting a key it waits for a stable release. Holding a digit produces a single entry.
- **Timing on the board.** The first 100 MHz implementation reported timing violations. I divided the clock by 20, routed it through a global buffer and recalculated the scan and display counters. The resulting design targets a 1 ms keypad frame and a 969 Hz display refresh. The [board wrapper](rtl/calculator_board_top.sv) also disables the unused display bank and exposes key events on LEDs for debugging.

Enter **1 → 2 → 3 → A → 4 → 5 → #** to display **168**. The next digit starts a fresh calculation, including after an error.

## Controls

| Key | Action |
| --- | --- |
| 0–9 | Enter up to three digits per operand. Additional digits are ignored. |
| A / B | Add / subtract |
| C / D | Multiply / divide, truncating toward zero |
| * or # | Save and display the result |
| SW0 | Low resets the calculator. High enables operation. |

The display supports −999 through 999. Both overflow and division by zero display **Err**. Separate status codes distinguish the two cases internally.

## Architecture

```mermaid
flowchart LR
    K[Matrix keypad] <-->|Rows and columns| S[Keypad scanner]
    S -->|Code, type, valid| C[Controller]
    S -->|Key code| M[Memory]
    C -->|Write and display controls| M
    M -->|Operands and operation| A[Signed ALU]
    A -->|Result and status| M
    M -->|Selected value and status| D[Display driver]
    D --> LED[Seven-segment display]
```

The [controller](rtl/calculator_controller.sv) accepts an operator only after a digit, then waits for the second operand. A one-cycle save state lets [memory](rtl/calculator_memory.sv) capture the [ALU](rtl/alu.sv) result before clearing the operand registers. The display continues to show the saved result until a new entry begins.

## Verification

**160 directed checks passed across nine testbenches.** A separate [exhaustive ALU test](verification/alu_exhaustive_tb.sv) passed **16,777,216 cases** under Verilator 5.054. It compares the RTL result and status with a 32-bit reference calculation for all 2,048 × 2,048 signed operand pairs and all four operations. This includes operands outside the keypad entry range.

The exhaustive test was added after the hardware demonstration. It covers the combinational ALU. The directed suite also exercises keypad events, controller sequencing, memory and display behavior.

Install GNU Make, a C++ compiler and Verilator 5 with timing support. From the repository root, run the full suite or a single test.

```sh
make test                 # Nine directed testbenches
make exhaustive           # All ALU input combinations
make calculator_top_tb    # End-to-end test alone
```

For the Python-packaged Verilator executable, use `make test VERILATOR=verilator-cli`. Build products go under `build/`.

| Testbench | Checks | Coverage |
| --- | ---: | --- |
| alu_tb | 22 | Signed arithmetic, limits and exceptions |
| calculator_memory_tb | 17 | Register writes, digit limits and display selection |
| calculator_display_tb | 44 | Segment patterns across four digit positions |
| calculator_keypad_tb | 18 | All 16 keys, held keys and brief presses |
| calculator_controller_tb | 10 | Valid and invalid input sequences |
| alu_memory_tb | 10 | Arithmetic and result storage |
| alu_memory_display_tb | 8 | Signed output, errors and recovery |
| keypad_display_tb | 6 | Key decoding, storage and segment output |
| calculator_top_tb | 25 | Five complete expressions through the simulated keypad |

All nine [testbenches](sim/) passed locally with Verilator 5.054, totaling **160 checks**. The [functional top](rtl/calculator_top.sv) uses accelerated simulation parameters supplied by the testbench. The suite excludes the board-specific clock buffer and physical pin assignments.

## Build for the Boolean Board

See [hardware setup and verification](docs/hardware.md) for wiring, timing and a short checkout sequence. To create the Vivado project from the repository root, run the following once in a Vivado-enabled shell.

```sh
vivado -mode batch -source scripts/create_project.tcl
```

Open `build/vivado/calculator.xpr`. The synthesis top is [calculator_board_top](rtl/calculator_board_top.sv). The simulation top is [calculator_top_tb](sim/calculator_top_tb.sv). Run implementation, inspect the clock and timing reports, then generate the bitstream and program the FPGA through Hardware Manager.

The source listings were recovered from the ECEN 2350 project report. The original prototype was demonstrated on hardware. The reconstructed Vivado project and [constraints](constraints/calculator_board_top.xdc) have not been rebuilt or timing-verified in Vivado.
