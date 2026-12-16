# Hardware setup

The target is a RealDigital Boolean Board with a Spartan-7 XC7S50-CSGA324-1 and a passive 4×4 matrix keypad. With power disconnected, connect the eight signal lines to Pmod A. Identify the rows and columns by continuity if the connector order is unknown. Leave the Pmod power and ground pins unused for this passive matrix.

| Key group | FPGA signal | Pmod A | Package pin | FPGA direction |
| --- | --- | ---: | --- | --- |
| 1 2 3 A | rows[0] | 1 | B13 | Output |
| 4 5 6 B | rows[1] | 2 | A13 | Output |
| 7 8 9 C | rows[2] | 3 | B14 | Output |
| * 0 # D | rows[3] | 4 | A14 | Output |
| 1 4 7 * | columns[0] | 7 | E12 | Input |
| 2 5 8 0 | columns[1] | 8 | D12 | Input |
| 3 6 9 # | columns[2] | 9 | C13 | Input |
| A B C D | columns[3] | 10 | C14 | Input |

The FPGA drives one row high and samples synchronized column inputs with internal pulldowns. Use one key at a time. The scanner requires 20 matching frames and a stable release before accepting the next press. LED 11 toggles with each accepted press. The other LEDs indicate the decoded code (0–9 for digits, 10 for equals and 12–15 for A–D).

## Timing

The board wrapper divides the 100 MHz oscillator by 20 and routes the 5 MHz clock through a BUFG. Confirm the generated clock appears with a 200 ns period in Vivado and check timing after routing.

- Each row uses 1,250 cycles (250 µs). A frame includes four rows and a frame-check cycle. Debounce and release each take approximately 20 ms.
- Each digit uses 20 blanking cycles, 20 setup cycles and 1,250 enabled cycles. Four digits take 1.032 ms, or about 969 Hz. Anodes and segments are active-low. The second bank stays disabled.

## Checkout

Set SW0 low, then high. Confirm that the display reads zero. Try the following sequences in order without resetting.

| Keys | Expected display |
| --- | --- |
| 123 A 45 # | 168 |
| 3 B 5 # | −2 |
| 12 C 12 # | 144 |
| 7 D 2 # | 3 |
| 999 A 1 # | Err |
| 10 D 0 # | Err |
| 8 D 2 # | 4 |

Hold a digit to check that it registers once. Toggle SW0 low to clear the display.

[RealDigital master constraints](https://www.realdigital.org/downloads/61d795fc036d2e6f356a59dcfaca41c4.txt) provide the onboard peripheral pin assignments.
