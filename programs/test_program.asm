; Add 5 and 3, then store the result at data address 0x14 (decimal 20).
; The corresponding hand-encoded ROM image is test_program.mem.

LDI   R1, 0x05
LDI   R2, 0x03
ADD   R3, R1, R2
STORE R3, [0x14]
HALT
