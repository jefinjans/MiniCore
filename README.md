# MiniCore

[![Verification](https://github.com/jefinjans/MiniCore/actions/workflows/verification.yml/badge.svg?branch=main&event=push)](https://github.com/jefinjans/MiniCore/actions/workflows/verification.yml)

MiniCore is an educational single-cycle 8-bit CPU in Verilog and SystemVerilog. It fetches 16-bit instructions from ROM, operates on four 8-bit registers, and reads and writes a separate 256-byte data RAM shared by ordinary data accesses and the stack.

The [architecture diagram](docs/architecture.md) follows a word from instruction fetch to writeback. The [instruction-set reference](docs/instruction-set.md) defines the encodings, and the [verification report](docs/verification.md) records the full suite and the key waveform transitions.

## Windows setup

1. Install the x64 Windows build of Icarus Verilog with its bundled GTKWave. The Phase 1 commands below work with Icarus 12. Keep the GTKWave component selected. [Icarus Verilog for Windows](https://bleyer.org/icarus/)
2. Install VS Code with the Windows x64 User Setup. PowerShell is enough to build and simulate. [VS Code for Windows](https://code.visualstudio.com/docs/setup/windows)
3. Open a fresh PowerShell window and run `iverilog -V`, `vvp -V`, `Get-Command gtkwave`, and `code --version`. If needed, add the Icarus installation's `bin` and `gtkwave\bin` directories to your user PATH, then reopen PowerShell.

On the development machine, the portable HDL tools live under `%LOCALAPPDATA%\Programs\MiniCore-HDL\app`.

## Run the full suite

With Icarus Verilog and PowerShell available, run from the MiniCore directory.

```powershell
./simulation/run-tests.ps1
```

The runner compiles the CPU in Verilog-2005 mode and runs all nine SystemVerilog testbenches. A successful run ends with `PASS full suite: 9 testbenches`. Logs and generated VCDs are written to `simulation/`. The [GitHub Actions workflow](.github/workflows/verification.yml) uses the same command and collects the simulation artifacts.

## Run Phase 1

From the directory containing this README, run the following in PowerShell.

```powershell
New-Item -ItemType Directory -Force simulation | Out-Null
iverilog -g2012 -Wall -s alu_tb -o simulation/alu_tb.vvp rtl/alu.v testbench/alu_tb.sv
if ($LASTEXITCODE -ne 0) { throw 'ALU compilation failed' }
vvp simulation/alu_tb.vvp
if ($LASTEXITCODE -ne 0) { throw 'ALU simulation failed' }
gtkwave simulation/alu.vcd simulation/alu.gtkw
```

The testbench checks 14 hand-calculated examples and every combination of the three-bit selector and two eight-bit operands. A successful run prints `PASS ALU: 524302 vectors (14 directed + 524288 exhaustive)`. A mismatch prints `FAIL` with the failing vector and exits with an error. The VCD captures the short directed sequence for waveform inspection.

- [`rtl/alu.v`](rtl/alu.v) implements the synthesizable Verilog ALU.
- [`testbench/alu_tb.sv`](testbench/alu_tb.sv) drives the inputs and checks the outputs using SystemVerilog.
- [Phase 1 design notes](docs/phase-1-alu.md) explain the design, flags, and waveform exercise.

## Run Phase 2

From the directory containing this README, run the following in PowerShell.

```powershell
New-Item -ItemType Directory -Force simulation | Out-Null
iverilog -g2012 -Wall -s register_file_tb -o simulation/register_file_tb.vvp rtl/register_file.v testbench/register_file_tb.sv
if ($LASTEXITCODE -ne 0) { throw 'Register file compilation failed' }
vvp simulation/register_file_tb.vvp
if ($LASTEXITCODE -ne 0) { throw 'Register file simulation failed' }
gtkwave simulation/register_file.vcd simulation/register_file.gtkw
```

The testbench reports `PASS register file: 35 read-pair checks`. See the [Phase 2 design notes](docs/phase-2-register-file.md) for the port behavior, verification cases, and waveform walkthrough.

## Run Phase 3

From the directory containing this README, run the following in PowerShell.

```powershell
New-Item -ItemType Directory -Force simulation | Out-Null
$rtl = @('rtl/program_counter.v', 'rtl/instruction_decoder.v', 'rtl/control_unit.v')
foreach ($bench in 'program_counter_tb', 'instruction_decoder_tb', 'control_unit_tb') {
    iverilog -g2012 -Wall -s $bench -o "simulation/$bench.vvp" @rtl "testbench/$bench.sv"
    if ($LASTEXITCODE -ne 0) { throw "$bench compilation failed" }
    vvp "simulation/$bench.vvp"
    if ($LASTEXITCODE -ne 0) { throw "$bench simulation failed" }
}
gtkwave simulation/control_unit.vcd simulation/control_unit.gtkw
```

The three testbenches check PC timing, instruction fields, the control truth table, and a clocked sequence wiring the decoder and control outputs into the PC. The [Phase 3 design notes](docs/phase-3-control.md) show how to read the trace.

## Run Phase 4

From the directory containing this README, run the following in PowerShell. The working directory lets the instruction ROM find its program image.

```powershell
New-Item -ItemType Directory -Force simulation | Out-Null
$rtl = @(Get-ChildItem -LiteralPath rtl -Filter '*.v' | ForEach-Object FullName)
foreach ($bench in 'instruction_memory_tb', 'data_memory_tb') {
    iverilog -g2012 -Wall -s $bench -o "simulation/$bench.vvp" @rtl "testbench/$bench.sv"
    if ($LASTEXITCODE -ne 0) { throw "$bench compilation failed" }
    vvp "simulation/$bench.vvp"
    if ($LASTEXITCODE -ne 0) { throw "$bench simulation failed" }
}
gtkwave simulation/instruction_memory.vcd simulation/instruction_memory.gtkw
gtkwave simulation/data_memory.vcd simulation/data_memory.gtkw
```

The two testbenches cover both ROM images, the example's fetch sequence, and all 256 byte addresses in RAM. The [Phase 4 memory notes](docs/phase-4-memory.md) describe memory timing and the waveforms. The [instruction-set reference](docs/instruction-set.md) gives the finalized encoding and example listing.

## Run Phase 5

From the directory containing this README, run the following in PowerShell. The CPU testbench loads both ROM images from `programs/`.

```powershell
New-Item -ItemType Directory -Force simulation | Out-Null
$rtl = @(Get-ChildItem -LiteralPath rtl -Filter '*.v' | ForEach-Object FullName)
iverilog -g2012 -Wall -s cpu_tb -o simulation/cpu_tb.vvp @rtl testbench/cpu_tb.sv
if ($LASTEXITCODE -ne 0) { throw 'CPU compilation failed' }
vvp simulation/cpu_tb.vvp
if ($LASTEXITCODE -ne 0) { throw 'CPU simulation failed' }
gtkwave simulation/cpu.vcd simulation/cpu.gtkw
```

A successful run reports `PASS example program: RAM[14]=08, R3=08, HALT held at PC=04` and passes the branch and reset checks. The [Phase 5 notes](docs/phase-5-cpu.md) describe the complete datapath and show when the result reaches RAM.

## Run Phase 6

From the directory containing this README, run the following in PowerShell. The stack test loads a demonstration program and two boundary test images.

```powershell
New-Item -ItemType Directory -Force simulation | Out-Null
$rtl = @(Get-ChildItem -LiteralPath rtl -Filter '*.v' | ForEach-Object FullName)
iverilog -g2012 -Wall -s stack_tb -o simulation/stack_tb.vvp @rtl testbench/stack_tb.sv
if ($LASTEXITCODE -ne 0) { throw 'Stack compilation failed' }
vvp simulation/stack_tb.vvp
if ($LASTEXITCODE -ne 0) { throw 'Stack simulation failed' }
gtkwave simulation/stack.vcd simulation/stack.gtkw
```

A successful run reports `PASS` for the stack demonstration, underflow, and overflow. The [Phase 6 notes](docs/phase-6-stack.md) explain the SP convention and show which RAM bytes to watch in GTKWave.
