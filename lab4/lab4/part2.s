.global _start

.equ LED, 0xff200000
.equ KEY, 0xff200050

# register contents
# s0: clock-count indicator (if 1, clock should count; if 0, counter is off)
# s1: clock number (starts at 0 and goes to 255, then cycles back around)
# s2: holds immediate 256 (used to check when clock needs to reset to 0)
# s3: counter used in delay
# t0: memory address of LED
# t1: memory address of KEY
# t2: value of edge capture register for KEY
# t3: reg used for intermediate calculations

_start:
    la t0, LED  # load address of LED into t0
    la t1, KEY  # load address of KEY into t1
    li s0, 0    # load clock-count indicator with 0 (counter is off)
    li s1, 0    # load clock number with 0
    li s2, 256  # s2 = 256

    loop:
        lw t2, 0xc(t1)  # load value of edge capture register for KEY
        beqz t2, clock_count # if edge-capture register indicates nothing, move onto clock_count

        # otherwise, we get here if a key is pressed
        
        # toggle clock-count indicator:
        # xor bit 0 of s0 with 1 to flip that bit, and keep all the other bits the same
        xori s0, s0, 0b0001      

        # reset edge-capture register:
        # load 4 lowest bits with 1 to clear any key press for keys 0, 1, 2, or 3
        li t3, 0b00001111   
        sw t3, 0xc(t1)

        clock_count:
            # check clock-count indicator (s0)
            # if indicator off, jump back to loop. 
            beqz s0, loop

            # otherwise, clock-count indicator on and continue counting

            # display number (s1) on LEDS
            sw s1, (t0)

            # Increment number, and reset number back to 0 when necessary.
            addi s1, s1, 1
            bne s1, s2, delay   # if number (s1) != 256 (s2), go ahead and jump to delay
            li s1, 0            # otherwise, number (s1) == 256, so reset it to 0.

            # do a delay
            delay:
                li s3, 2500000  # load local delay counter (s3) with 2 500 000
                delay_loop:
                    addi s3, s3, -1
                    beqz s3, loop   # if delay counter == 0, delay is done.
                    j delay_loop    # otherwise, delay_loop countinues
