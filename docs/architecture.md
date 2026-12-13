# MiniCore CPU architecture

MiniCore is a single-cycle 8-bit processor with four general-purpose registers, a 16-bit instruction word, and separate instruction and data memories. The [CPU top level](../rtl/cpu.v) wires the datapath, control signals, and clocked state together.

```mermaid
flowchart LR
    subgraph FETCH [Fetch and decode]
        PC[8-bit program counter]
        ROM[256-word instruction ROM]
        DEC[Instruction decoder]
        CTRL[Control unit]
        PC -->|Word address| ROM
        ROM -->|16-bit word| DEC
        DEC -->|Opcode| CTRL
    end

    subgraph DATA [Operands and writeback]
        RF[Four 8-bit registers]
        ALU[8-bit ALU]
        FLAGS[Z C N status register]
        SP[8-bit stack pointer]
        ADDR[Data address selector]
        RAM[256-byte data RAM]
        WB[Register writeback selector]
        RF -->|Two operands| ALU
        RF -->|STORE or PUSH byte| RAM
        ALU -->|Result| WB
        ALU -->|New flags| FLAGS
        SP -->|SP or SP plus 1| ADDR
        ADDR -->|Byte address| RAM
        RAM -->|LOAD or POP byte| WB
        WB -->|Destination byte| RF
    end

    DEC -->|Register addresses| RF
    DEC -->|Literal| WB
    DEC -->|Direct data address| ADDR
    DEC -->|Branch target| PC
    FLAGS -->|Stored zero flag| CTRL
    CTRL -->|Increment, load, or hold| PC
    CTRL -->|Operation| ALU
    CTRL -->|Writeback source| WB
    CTRL -->|Direct or stack address| ADDR
    CTRL -->|PUSH or POP| SP
```

Between rising edges, ROM supplies the current instruction, and the decoder, register read ports, ALU, and RAM read port settle. Control selects the writeback byte and determines which state updates are enabled. An instruction can read operands and compute a result within one cycle because those paths are combinational.

| Clocked state | What happens on the rising edge |
| --- | --- |
| PC | Resets to `00`, increments by one word, loads an absolute target, or holds. |
| Register file | Resets to zero or writes the selected ALU result, literal, or RAM byte into `Rd`. |
| Z, C, N flags | Reset to zero or capture the flags from an ALU instruction. `JZ` uses the saved zero flag. |
| Data RAM | An enabled `STORE` or `PUSH` writes one byte. CPU reset suppresses writes. |
| Stack pointer | Resets to `FF`, decrements for a successful `PUSH`, or increments for a successful `POP`. |

`HALT`, a reserved opcode, and a stack boundary fault hold the PC and prevent instruction writes. The stack occupies RAM addresses `80`–`FF`, leaving `00`–`7F` for ordinary data when programs follow the stack convention. [Instruction set](instruction-set.md) · [Stack design](phase-6-stack.md)
