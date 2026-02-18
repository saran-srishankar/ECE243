# Program to toggle LED 0 on and off in response to key 2 being pressed and released, using edge capture register.

.global _start

.equ KEY, 0xff200050
.equ LED, 0xff200000

# register contents
# t0: address of key
# t1: address of led
# t2: value to pass into LED 0
# t3: value of edge capture register
# t4: use to reset edge capture register

_start:
    la t0, KEY
    la t1, LED
    li t2, 1

poll:
    lw t3, 0xc(t0)      # load edge capture register for key
    # and t3 with 0b0100 or 0x4 to get only the second bit
    andi t3, t3, 0b100  
    beqz t3, poll       # if t3 is still 0, jump back to poll

# if we get here, then t3 == 0b100, so key 2 was pressed and released
sw t2, (t1)     # load value into LED 0

# change t2 to it's opposite value
# do this by xor'ing t2 with 0b1. The 0's will maintain the other bits, and the 1 with flip bit 0.
xori t2, t2, 0b1

# turn off edge-capture register by loading 1 into bit 2 of edge-capture register
li t4, 0b100
sw t4, 0xc(t0)

j poll  # jump back to poll

