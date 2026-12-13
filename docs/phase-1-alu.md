# Phase 1 · Arithmetic logic unit

The ALU takes two 8-bit inputs and a 3-bit operation selector. It is combinational. In simulation, outputs settle when the inputs change. In hardware, the path through the gates takes time, so a later register must sample the outputs after they settle. A CPU can use the ALU output for writeback and capture the flags for branches in a later instruction.

```text
 a[7:0] ───┐
 b[7:0] ───┼──► Arithmetic and logic ──► result[7:0] ──► zero, negative
 op[2:0] ──┘               └───────────► carry
```

## Interface

| `op` | Operation | `result` | `carry` |
| --- | --- | --- | --- |
| `000` | ADD | Low eight bits of `a + b` | Ninth sum bit |
| `001` | SUB | Low eight bits of `a - b` | `1` when unsigned `a >= b` |
| `010` | AND | `a & b` | `0` |
| `011` | OR | `a \| b` | `0` |
| `100` | XOR | `a ^ b` | `0` |
| `101` | NOT | `~a` | `0` |
| `110`, `111` | Reserved | `0x00` | `0` |

Zero is `1` when the result byte is `0x00`. Negative is the result's top bit, which indicates a negative value when the result byte is interpreted as two's complement. The CPU instruction encoding will be designed later. These three bits select an ALU operation.

Addition zero-extends each input to nine bits so the carry has somewhere to go. Subtraction wraps modulo 256 and uses unsigned comparison to indicate whether a borrow was needed. `0xFF + 0x01` produces `0x00` with carry and zero set. `0x7F + 0x01` produces `0x80` with negative set and carry clear. The latter crosses the signed range from 127 to −128 and illustrates that unsigned carry and signed overflow describe different events. Phase 1 exposes the three requested flags.

In the Verilog RTL, `always @*` reevaluates the operation on any relevant input change. Every path assigns a result and a carry, so the ALU needs no storage. The SystemVerilog testbench uses `logic`, an automatic task, and `$fatal` to exercise the RTL and report failures. The `#1` delay gives combinational outputs time to settle between test vectors in simulation.

## Read the waveform

Open `simulation/alu.vcd` with `simulation/alu.gtkw` in GTKWave to display `op`, `a`, `b`, `result`, `carry`, `zero`, and `negative`. Use Zoom Fit to see the first 14 ns. The data signals are displayed in hexadecimal and the operation selector is displayed in binary.

| Time | Inputs | Result | C | Z | N |
| --- | --- | --- | --- | --- | --- |
| 0 ns | `05 + 03` | `08` | 0 | 0 | 0 |
| 1 ns | `FF + 01` | `00` | 1 | 1 | 0 |
| 2 ns | `7F + 01` | `80` | 0 | 0 | 1 |
| 3 ns | `80 + 80` | `00` | 1 | 1 | 0 |
| 4 ns | `00 - 01` | `FF` | 0 | 0 | 1 |
| 5 ns | `80 - 01` | `7F` | 1 | 0 | 0 |
| 6 ns | `09 - 09` | `00` | 1 | 1 | 0 |

Place the GTKWave marker between 3 and 4 ns to read the `80 + 80` vector. The full sum is `0x100`, so the result byte is `0x00` and its top bit is clear.

## Verification results

| Check | Status | Evidence |
| --- | --- | --- |
| Verilog RTL compilation | PASS | Icarus 12 compiled `rtl/alu.v` in Verilog-2005 mode with `-Wall`. |
| ALU behavior | PASS | All 524,302 SystemVerilog checks passed, including arithmetic wraparound, carry, borrow, and both reserved selectors. |
| Directed waveform | PASS | GTKWave displayed the expected results and flag transitions over the 14 ns trace. |
