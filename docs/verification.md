# Verification report

**December 13, 2026 · PASS.** Icarus Verilog 12 compiled the CPU top in Verilog-2005 mode with `-Wall` and passed all nine SystemVerilog simulation testbenches on Windows. Run `./simulation/run-tests.ps1` from MiniCore to reproduce the suite. The command writes separate logs under `simulation/`.

| Testbench | Status | Coverage and observed result |
| --- | --- | --- |
| `alu_tb` | PASS | 524,302 vectors covered all selectors and operand pairs plus 14 directed checks for results and flags. |
| `register_file_tb` | PASS | 35 read-pair checks covered all four writable registers, all 16 read-address pairs, reset priority, and clock-edge timing. |
| `program_counter_tb` | PASS | 524 checks covered load, increment, hold, synchronous reset, and the `FF` to `00` wrap. |
| `instruction_decoder_tb` | PASS | All five fields matched the expected values for all 65,536 instruction words. |
| `control_unit_tb` | PASS | 32 opcode and zero-flag combinations plus 13 clocked integration steps. The table includes `PUSH`, `POP`, and reserved opcode `F`. |
| `instruction_memory_tb` | PASS | 512 address reads across the loaded and blank ROMs and seven fetch checks through `HALT`. |
| `data_memory_tb` | PASS | 265 read checks covered all 256 addresses, access enables, and read-before-write behavior. |
| `cpu_tb` | PASS | The sum program stored `08` at `14` and held at `HALT` with PC `04`. A second program checked `LOAD`, both `JZ` paths, and `JMP`. A reset blocked a pending store. |
| `stack_tb` | PASS | Last-in, first-out order, empty-pop protection, all 128 stack slots, full-push protection, and reset recovery. |

## Key waveform transitions

The suite generates the VCDs below in `simulation/`. Each has a corresponding `.gtkw` signal layout. Open a VCD and its same-named layout in GTKWave, then choose **Zoom Fit**.

| Trace | Where to look | What the signals show |
| --- | --- | --- |
| `alu.vcd` | 3–4 ns | `80 + 80` wraps to `00`. Carry and zero are high and negative is low. |
| `register_file.vcd` | 15 ns | A rising clock edge writes `A0` to R0, and both read ports show it when they select R0. |
| `control_unit.vcd` | 66 ns and 76 ns | The same `JZ 25` falls through to `03` with zero clear and jumps to `25` with zero set. |
| `instruction_memory.vcd` | 31 ns and 40 ns | The example fetches `STORE` at PC `03` and then reaches `HALT` at PC `04`. |
| `data_memory.vcd` | 16 ns and 21 ns | The rising edge writes `08` to `14`. The read stays `08` through the falling edge. |
| `cpu.vcd` | 35 ns and 45 ns | ADD commits R3=`08`. STORE commits RAM[`14`]=`08` on the next rising edge, then the PC holds at `04`. |
| `stack.vcd` | 35–65 ns | The two pushes write `11` to `FF` and `22` to `FE`. The two pops update R0 to `22` and R3 to `11`. SP returns to `FF`. |

The repository includes two reference traces from this run. They open with the layouts in `simulation/` without rerunning the tests.

```powershell
gtkwave docs/waveforms/cpu.vcd simulation/cpu.gtkw
gtkwave docs/waveforms/stack.vcd simulation/stack.gtkw
```

[CPU reference VCD](waveforms/cpu.vcd) · [Stack reference VCD](waveforms/stack.vcd)
