# Program written to test key presses. Polls for key1 press (press only) at which point it'll load 2 into t2.

.global _start

.equ KEY_BASE, 0xff200050

# register contents:
# t0: address of KEYs on DE1-SoC
# t1: contents of KEYs

_start:
    la t0, KEY_BASE # load address of key

poll:
    lw t1, (t0)     # load value of keys into t1

    # we want to know if key 1 is pressed
    # and t1 with 2, so everything except bit 1 is set to 0
    andi t1, t1, 2

    # t1 is now either 0x2 or 0x0

    # if t1 == 0, jump back to poll, since button was not pressed
    beqz t1, poll

    # we get here if t1 == 2
    mv t2, t1

# infinite end loop
done:
    j done
