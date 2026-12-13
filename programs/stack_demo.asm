; The second value pushed must be the first value popped.

LDI   R1, 0x11
LDI   R2, 0x22
PUSH  R1
PUSH  R2
POP   R0
POP   R3
STORE R0, [0x15]
STORE R3, [0x16]
HALT
