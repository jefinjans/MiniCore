# Phase 5 · Single-cycle CPU

[`cpu.v`](../rtl/cpu.v) connects the Phase 1–4 RTL. Its external inputs are `clk` and `reset`. The `INIT_FILE` parameter names a program ROM image. The output `pc` shows the current instruction address, `halted` identifies `HALT`, and `illegal` identifies a reserved opcode. The PC holds when either instruction is decoded, so that status persists until reset with a fixed ROM image.

The [Phase 6 stack extension](phase-6-stack.md) adds the `sp` and `stack_fault` outputs.

```text
PC ─► instruction ROM ─► decoder ─► register addresses, literal or target
                            └─────► control ◄──── stored zero flag
                                      │
                                      └─► enables, ALU operation, writeback select, next PC

Register file ─► ALU ───────────┐
             └─► data RAM ──────┼─► writeback selection ─► destination register
Decoder immediate ──────────────┘
ALU status outputs ─► clocked Z/C/N flags
```

Between rising edges, the PC addresses ROM, the decoder splits the instruction, and the control unit chooses the operation. Register reads, the ALU, data RAM reads, and the writeback choice are combinational. `LDI` writes the literal, an ALU operation writes the result and records the flags, and `LOAD` writes the RAM read value. `STORE` uses the first source register as its byte and the decoder's immediate as its address. `JZ` uses the stored zero flag from an earlier ALU instruction to choose the next PC.

The next rising edge commits the selected updates and changes the PC. Reset takes priority and clears the PC, registers, and flags. It also suppresses RAM writes. The RAM array keeps its contents across CPU reset and starts uninitialized at the beginning of simulation.

## Example execution

The [example ROM](../programs/test_program.mem) executes after the rising edge at 5 ns resets the PC to `00`. Values below are hexadecimal unless they specify a time.

| Rising edge | Instruction at the PC before the edge | Committed result | PC after the edge |
| --- | --- | --- | --- |
| 15 ns | `00` · `LDI R1, 05` | R1 becomes `05` | `01` |
| 25 ns | `01` · `LDI R2, 03` | R2 becomes `03` | `02` |
| 35 ns | `02` · `ADD R3, R1, R2` | R3 becomes `08`, and Z/C/N are all clear | `03` |
| 45 ns | `03` · `STORE R3, [14]` | The RAM byte at `14` becomes `08` | `04` |
| 55 ns onward | `04` · `HALT` | Registers, RAM, and flags hold | `04` |

`halted` goes high when the PC reaches `04` after the store edge. Open `simulation/cpu.vcd` with `simulation/cpu.gtkw` and choose **Zoom Fit**. At 45 ns, the traced RAM byte at `14` changes to `08`, the PC changes to `04`, and the write enable drops as `HALT` is decoded.

## Verification results

| Check | Evidence |
| --- | --- |
| Verilog RTL | The complete `cpu` top compiled in Verilog-2005 mode with `-Wall`. |
| Example program | ROM fetch, register writeback, ADD, and STORE produced R3=`08` and RAM[`14`]=`08`. The PC and state held at `HALT` for three more rising edges. |
| CPU waveform | GTKWave showed RAM[`14`] changing to `08` on the 45 ns rising edge, followed by `halted` high at PC `04`. |
| Memory and branch integration | A [second ROM](../programs/branch_test.mem) exercised `LOAD`, both outcomes of `JZ` using saved flags, an absolute `JMP`, and a final store of `0A` at `22`. |
| Reset during a pending store | The test restarted the second ROM and asserted reset at its first `STORE`. Reset cleared the PC and prevented `05` from replacing the retained `0A` in RAM. |
| Earlier modules | All seven unit and partial-integration testbenches from Phases 1–4 passed again. |
