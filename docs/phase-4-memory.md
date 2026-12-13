# Phase 4 · Instruction and data memory

MiniCore uses separate instruction and data arrays. The program counter selects a 16-bit word from instruction ROM. A `LOAD` or `STORE` uses the instruction's low byte to address data RAM. Separate arrays let the CPU fetch a word and access data during the same cycle.

```text
PC ──► instruction ROM ──► instruction decoder ──► opcode and imm8
                                                        │
                         register source ──► data RAM ◄─┘ address
                                                 └─► byte for register writeback
```

[`instruction_memory.v`](../rtl/instruction_memory.v) takes an eight-bit `address` and continuously outputs the selected `instruction`. At simulation start every word is initialized to `C000` (`HALT`), then a nonempty `INIT_FILE` overlays the program with `$readmemh`. Omitting the parameter gives a ROM filled with `HALT`. The image uses `@00` to set the starting word address and four hex digits per subsequent word. Run the simulator from the MiniCore directory so it can find `programs/test_program.mem`.

[`data_memory.v`](../rtl/data_memory.v) shares one eight-bit address between its read and write paths. `read_enable` exposes the addressed byte asynchronously and otherwise drives `00`. `write_enable` stores `write_data` on the rising edge. When a read and write target the same byte, the read shows the old value before the edge and the new value after the clocked write settles. RAM starts uninitialized in simulation, so a program must write a byte before relying on its contents.

## Verification and waveforms

| Check | Status | Evidence |
| --- | --- | --- |
| Verilog RTL compilation | PASS | All RTL compiled in Verilog-2005 mode with `-Wall`. |
| Instruction memory | PASS | All 256 words in the program ROM and all 256 words in the default ROM matched expectations. |
| Program fetch | PASS | Seven checks covered the five example words and two extra edges holding the PC at `HALT`. The ROM, decoder, control, and PC were wired together. |
| Data memory | PASS | 265 checks covered every byte address, disabled reads and writes, both clock edges, and reading across a write. |
| Memory waveforms | PASS | GTKWave showed the store request and halt in the fetch trace, and the rising-edge write and readback in the RAM trace. |
| Earlier phases | PASS | All five earlier testbenches passed. |

In the [instruction-set reference](instruction-set.md), the example's final data value is `08` at address `14`. The Phase 4 fetch test verifies which instructions and write requests the ROM produces, and the RAM test independently drives a write of `08` to `14` and reads it back. The [Phase 5 CPU test](phase-5-cpu.md) verifies the store using the complete datapath.

Open the traces using the commands in the [README](../README.md) and use **Zoom Fit**. In `instruction_memory.vcd`, the PC reaches `03` with `mem_write` high for the `STORE` and then holds at `04` with `halt` high. In `data_memory.vcd`, the read at address `14` changes from `B1` to `08` at the 16 ns rising edge and holds through the falling edge at 21 ns.
