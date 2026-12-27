.global _start
_start:
    addi x28, x0, 0x5
    addi x29, x0, 0x9
    add  x30, x28, x29

    # Signal "PASS and exit" to Spike (and later KyteV)
    la   x5, tohost
    addi x6, x0, 1
    sw   x6, 0(x5)

halt:
    j    halt