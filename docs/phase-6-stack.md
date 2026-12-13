# Phase 6 · Stack pointer, PUSH, and POP

The stack uses bytes `0x80` through `0xFF` in the existing 256-byte data RAM. The 8-bit stack pointer (`SP`) names the next free byte and resets to `0xFF`. As values are pushed, the stack grows toward lower addresses. `SP=0x7F` means all 128 slots are occupied, and `SP=0xFF` means the stack is empty.

| Instruction | RAM address selected during the cycle | State committed on the rising edge |
| --- | --- | --- |
| `PUSH Rs1` (`D`) | `SP` | Write the byte from `Rs1` to RAM and decrement `SP`. |
| `POP Rd` (`E`) | `SP + 1` | Write the byte read from RAM into `Rd` and increment `SP`. |

[`control_unit.v`](../rtl/control_unit.v) emits the stack operation and the existing RAM and register enables. [`cpu.v`](../rtl/cpu.v) selects the effective data address. For `LOAD` and `STORE` it comes from the instruction. For `PUSH` and `POP` it comes from `SP`. A push uses the same register-source and RAM-write paths as `STORE`. A pop uses the same RAM-read and register-writeback paths as `LOAD`. Both advance the PC on success. See the [instruction set](instruction-set.md) for the instruction fields.

Ordinary `LOAD` and `STORE` can address the whole RAM, including bytes occupied by stack entries. Keep ordinary program data below `0x80` to avoid overwriting the stack. A pop releases a slot for reuse, and reset restores the empty pointer while RAM retains its bytes.

A push on a full stack or a pop on an empty one asserts `stack_fault`. The CPU holds the PC and SP and blocks the pending write, so the offending instruction stays selected until reset. This gives boundary failures an observable result without introducing an exception handler.

## Demonstration and waveform

The [assembly program](../programs/stack_demo.asm) and [ROM image](../programs/stack_demo.mem) push `0x11` and then `0x22`, then pop into R0 and R3. This demonstrates last-in, first-out order. The program stores the returned bytes in ordinary RAM at `0x15` and `0x16` and halts with the stack empty.

| Rising edge | Instruction | RAM access | SP after edge | Result |
| --- | --- | --- | --- | --- |
| 35 ns | `PUSH R1` | Write `11` at `FF` | `FE` | First stack entry |
| 45 ns | `PUSH R2` | Write `22` at `FE` | `FD` | Second stack entry |
| 55 ns | `POP R0` | Read `22` from `FE` | `FE` | `R0 = 22` |
| 65 ns | `POP R3` | Read `11` from `FF` | `FF` | `R3 = 11` |

Open `simulation/stack.vcd` with `simulation/stack.gtkw` and choose **Zoom Fit**. On a push edge, the RAM byte changes using the address selected before the edge. On a pop edge, the destination register changes using the byte read before the edge. The PC then moves to the next instruction, which can select a different RAM address immediately.

## Verification results

| Check | Status | Evidence |
| --- | --- | --- |
| Demonstration | PASS | RAM at `FF` and `FE` contains `11` and `22`. The pops produce `22` in R0 and `11` in R3. The program stores those bytes at `15` and `16` and halts with `SP=FF`. |
| Empty pop | PASS | The fault holds the PC at the `POP`, holds `SP=FF`, and preserves the destination register's previous value. |
| Full push | PASS | All 128 legal writes cover `FF` down to `80`. An additional push holds `SP=7F` and leaves the ordinary RAM byte at `7F` unwritten. Reset restores the empty pointer and preserves the RAM data. |
| Waveform | PASS | GTKWave shows writes at 35 and 45 ns, followed by register updates at 55 and 65 ns in reverse order. |
| Earlier behavior | PASS | All eight earlier testbenches passed again, including the sum program and the updated control truth table. |
