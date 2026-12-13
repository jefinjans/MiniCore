# MiniCore instruction set

MiniCore operates on eight-bit data and has four general-purpose registers, R0 through R3. Each instruction is one 16-bit word. The PC addresses 256 instruction words, and data addresses select bytes in a separate 256-byte memory. Both address spaces run from `00` through `FF` in hexadecimal.

| Bits | Field | Meaning |
| --- | --- | --- |
| `15:12` | `opcode` | Operation |
| `11:10` | `rd` | Destination register when the instruction writes one |
| `9:8` | `rs1` | First ALU operand or data register for `STORE` and `PUSH` |
| `7:6` | `rs2` | Second ALU operand for a binary operation |
| `7:0` | `imm8` | Literal, absolute data address, or absolute instruction address |

Register numbers are encoded as `00` for R0 through `11` for R3. The `rs2` field is part of the low byte, so an instruction uses either `rs2` or `imm8`. Set unused bits to zero in program images. The decoder exposes the raw fields, and control ignores the fields unused by the opcode.

| Opcode (hex) | Assembly | Effect | Next PC |
| --- | --- | --- | --- |
| `0` | `ADD Rd, Rs1, Rs2` | `Rd ← Rs1 + Rs2` | `PC + 1` |
| `1` | `SUB Rd, Rs1, Rs2` | `Rd ← Rs1 − Rs2` | `PC + 1` |
| `2` | `AND Rd, Rs1, Rs2` | `Rd ← Rs1 AND Rs2` | `PC + 1` |
| `3` | `OR Rd, Rs1, Rs2` | `Rd ← Rs1 OR Rs2` | `PC + 1` |
| `4` | `XOR Rd, Rs1, Rs2` | `Rd ← Rs1 XOR Rs2` | `PC + 1` |
| `5` | `NOT Rd, Rs1` | `Rd ← NOT Rs1` | `PC + 1` |
| `6` | `NOP` | Advance with no data effect | `PC + 1` |
| `7` | `LDI Rd, imm8` | `Rd ← imm8` | `PC + 1` |
| `8` | `LOAD Rd, [imm8]` | `Rd ← data[imm8]` | `PC + 1` |
| `9` | `STORE Rs1, [imm8]` | `data[imm8] ← Rs1` | `PC + 1` |
| `A` | `JMP imm8` | Jump to the instruction word at `imm8` | `imm8` |
| `B` | `JZ imm8` | Jump if the stored zero flag is set | `imm8` if `Z=1`, `PC + 1` otherwise |
| `C` | `HALT` | Assert `halt` and disable writes | Hold |
| `D` | `PUSH Rs1` | `data[SP] ← Rs1`, then `SP ← SP − 1` | `PC + 1`, or hold on full stack |
| `E` | `POP Rd` | `Rd ← data[SP + 1]`, then `SP ← SP + 1` | `PC + 1`, or hold on empty stack |
| `F` | Reserved | Assert `illegal` and disable writes | Hold |

Sequential advancement wraps from `FF` to `00`. Arithmetic results are stored modulo 256. Only `ADD` through `NOT` update the zero, carry, and negative flags. Carry on `SUB` means no unsigned borrow, and carry is clear for logical operations. See the [ALU notes](phase-1-alu.md) for flag examples.

Internally, `writeback_sel` values `00`, `01`, and `10` select the ALU result, the literal, and the memory byte, respectively. The six ALU opcodes use the same low three bits as the corresponding ALU selectors.

The stack uses data addresses `80` through `FF`. `SP` resets to `FF` and reaches `7F` when all 128 slots are occupied. `PUSH` uses only `rs1`; `POP` uses only `rd`. A boundary violation asserts `stack_fault` and holds the instruction with no state updates. See the [stack notes](phase-6-stack.md) for examples and the reset behavior.

## Example program

The example is recorded as [assembly](../programs/test_program.asm) and a [hand-encoded ROM image](../programs/test_program.mem).

| Word address | Hex word | Assembly |
| --- | --- | --- |
| `00` | `7405` | `LDI R1, 0x05` |
| `01` | `7803` | `LDI R2, 0x03` |
| `02` | `0D80` | `ADD R3, R1, R2` |
| `03` | `9314` | `STORE R3, [0x14]` |
| `04` | `C000` | `HALT` |

`ADD R3, R1, R2` encodes as `0000_11_01_10_000000`. That is the ADD opcode, destination R3, sources R1 and R2, and six unused bits. The integrated CPU test verifies `08` in data byte `14` (decimal 20) and the halt at PC `04`. [Phase 5 CPU notes](phase-5-cpu.md)
