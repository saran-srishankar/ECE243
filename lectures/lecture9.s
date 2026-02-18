.global _start

.equ LED, 0xff200000
.equ SW, 0xff200040

# register contents:
# t0: address of LED
# t1: address of SW
# t2: contents of SW

_start:
    la t0, LED
    la t1, SW

    loop:
        # read switches
        lw t2, (t1)
        # store switches into LEDs
        sw t2, (t0)
        j loop