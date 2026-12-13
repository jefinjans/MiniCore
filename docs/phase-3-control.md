# Phase 3 · Program counter and instruction control

The program counter (PC) holds an 8-bit instruction word address. A rising clock edge clears it to `00` during reset. Otherwise an enabled PC loads the supplied target when `load` is high or increments by one when `load` is low. A disabled PC holds its address. The 8-bit count naturally wraps from `FF` to `00`.

```text
16-bit instruction ─► instruction decoder ─┬─► rd, rs1, rs2 to the datapath
                                           ├─► imm8 to the PC target and datapath
                                           └─► opcode ─► control unit ─► enables and selectors
                                           zero flag ──►     └─────────► PC enable and load
```

The decoder uses wire slices. The control unit looks at the opcode and, for `JZ`, the current zero flag. It selects ALU and writeback inputs and determines which units may update. The Phase 3 testbench supplies the instruction word and the zero flag directly. When the CPU is integrated, instruction memory will supply the word at the PC address and the status register will supply the stored flag.

## Instruction encoding

The processor operates on 8-bit data, and each instruction occupies one 16-bit word. The extra bits let one word hold three register addresses or a full 8-bit literal or address. See the [instruction-set reference](instruction-set.md) for the finalized field layout, opcode table, and writeback selectors.

For example, `B025` decodes to `JZ 0x25`. With `Z=0`, `pc_enable=1` and `pc_load=0`, so the PC increments on the next rising edge. With `Z=1`, both controls are high, so the PC loads `25` on the next edge.

## Verification and waveform

| Check | Status | Evidence |
| --- | --- | --- |
| Verilog RTL compilation | PASS | All three modules compiled in Verilog-2005 mode with `-Wall`. |
| Program counter | PASS | 524 checks covered reset priority, synchronous timing, load, hold, both clock edges, and a full 256-step count through wraparound. |
| Instruction decoder | PASS | All five fields matched the expected values for every one of the 65,536 instruction words. |
| Control truth table | PASS | All outputs matched the expected controls for all 16 opcodes with both zero flag values. |
| Decoder, control, and PC integration | PASS | A 13-step sequence exercised ordinary advancement, both `JZ` paths, jump, wrap, halt, an illegal opcode, and reset. |
| Integration waveform | PASS | GTKWave showed the fall-through to `03`, the branch to `25`, and the hold at `40` during halt and the reserved opcode. |
| Earlier modules | PASS | The ALU passed all 524,302 checks and the register file passed all 35 checks. |

Run the Phase 3 commands in the [README](../README.md) and use **Zoom Fit** in GTKWave. Compare the two `B025` cycles. At the 66 ns rising edge, zero is clear and `pc` advances from `02` to `03`. At the 76 ns rising edge, zero is set and `pc` loads `25`. Later, `HALT` and the reserved instruction keep `pc` at `40` until reset.
