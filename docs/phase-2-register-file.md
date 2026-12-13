# Phase 2 · Register file

The register file stores four independent bytes, named R0 through R3. All four registers are writable. The two read ports select operands independently, so an instruction such as `ADD R3, R1, R2` can read R1 and R2 together and write the ALU result to R3 on a rising edge.

```text
clk, reset, write_enable, write_addr, write_data ──► R0 / R1 / R2 / R3
                                                    │            │
read_addr_a ──► 4-to-1 read selector ◄───────────────┘            │
                 └─► read_data_a                                │
read_addr_b ──► 4-to-1 read selector ◄────────────────────────────┘
                 └─► read_data_b
```

| Port | Width | Behavior |
| --- | --- | --- |
| `clk` | 1 | Storage changes on the rising edge. |
| `reset` | 1 | High clears all four bytes on the rising edge and takes priority over writes. |
| `write_enable` | 1 | High allows a write on the rising edge when reset is low. |
| `write_addr` | 2 | Selects the register to write. |
| `write_data` | 8 | Byte to store. |
| `read_addr_a`, `read_addr_b` | 2 each | Select the two registers independently. |
| `read_data_a`, `read_data_b` | 8 each | Reflect the selected registers after the combinational paths settle. |

[`register_file.v`](../rtl/register_file.v) declares the storage as `reg [7:0] registers [0:3]`. The packed range `[7:0]` gives each entry eight bits. The unpacked range `[0:3]` gives the array four entries. A clocked block uses nonblocking assignments for storage. Two continuous assignments implement the reads. When a read selects the register being written, it sees the old byte before the edge and the new byte after the clocked update settles. Use a reset edge before relying on the initial contents in simulation.

## Read the waveform

Run the Phase 2 commands in the [README](../README.md), then use **Zoom Fit** in GTKWave.

- At 4 ns, `reset` and `write_enable` are both high at the rising edge. R0 reads `00` even though the pending write data is `FF`.
- At 15 ns, both read ports point to R0. Both outputs change from `00` to `A0` on the rising edge. When the write data changes to `FF` and the clock falls at 20 ns, both outputs hold `A0`.
- From 54 ns to 70 ns, the clock stays low while the testbench walks through all 16 read-address pairs. Watch the read results track their addresses independently.

## Verification results

| Check | Status | Evidence |
| --- | --- | --- |
| Verilog RTL compilation | PASS | Icarus compiled the module in Verilog-2005 mode with `-Wall`. |
| Register file behavior | PASS | 35 read-pair checks covered writes, reset priority and timing, both clock edges, and all 16 read-address pairs. |
| Register file waveform | PASS | GTKWave showed both read outputs changing to `A0` on the 15 ns rising edge and tracking independent read addresses while the clock stayed low. |
| ALU regression | PASS | The Phase 1 testbench passed all 524,302 checks. |
