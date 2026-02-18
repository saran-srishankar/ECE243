.global _start

.equ LED, 0xff200000
.equ KEY, 0xff200050
.equ HARDWARE_TIMER, 0xff202000

# register contents
# s0: clock-count indicator (if 1, clock should count; if 0, counter is off)
# s1: value of seconds for clock
# s2: value of hundreths of seconds for clock
# s3: 10-bit value to display on LED (SSS:HHHHHHH) - low 7 bits for hundredths, high 3 bits for secs
# s4: memory address of hardware timer
# s5: reg used to store values into hardware timer
# s6: reg used to poll timeout TO (bit 0 of status register)

# t0: memory address of LED
# t1: memory address of KEY
# t2: value of edge capture register for KEY
# t3: reg used for intermediate calculations

_start:
    # initialization

    la t0, LED  # load address of LED into t0
    la t1, KEY  # load address of KEY into t1
    la s4, HARDWARE_TIMER   # load address of HARDWARE_TIMER into s4
    li s0, 0    # load clock-count indicator with 0 (counter is off)
    li s1, 0    # load 0 as initial amount of seconds for clock
    li s2, 0    # load 0 as initial hundredths of seconds for clock

    # initialize hardware timer:

    # load 0 into CONT (bit 1 of control register) - we want only one 0.01 sec count from hardware
    li s5, 0b0000       # s5 is reg used to store values into hardware timer
    sw s5, 4(s4)        # s4 is reg for memory address of hardware timer

    # load 0 into T0 (bit 0 of status register) - ensure timeout is off
    li s5, 0b0001
    sw s5, (s4)
    
    loop:
        lw t2, 0xc(t1)  # load value of edge capture register for KEY
        beqz t2, clock_count # if edge-capture register indicates nothing, move onto clock_count

        # otherwise, we get here if a key is pressed and released
        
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

            # display time (s3) on LEDS:

            # secs (s1) and hundredths (s2)
            slli s3, s1, 7  # shift s1 7 bits left, and store into s3
            # low 16 bits of s3 look like: 0b0000 00SS S000 0000
            # where S represents 3 bit binary for current seconds

            # or s3 with s2, so s3 low 16 bits of s3 look like 0b0000 00SS SHHH HHHH
            or s3, s3, s2  

            sw s3, (t0) # load s3 into LEDs

            # Increment hundredths, and reset hundredths (s2) and seconds (s1) back to 0 when necessary

            addi s2, s2, 1      # increment hundredths

            li t3, 100          # using t3 for intermediate comparison          
            bne s2, t3, delay   # if hundredths != 100 (t3), go ahead and jump to delay
            li s2, 0            # otherwise, hundredths == 100, so reset it to 0
            
            addi s1, s1, 1      # increment seconds by 1

            li t3, 8            # using t3 for intermediate comparison
            bne s1, t3, delay   # if seconds != 8 (t3), go ahead and jump to delay
            li s1, 0            # otherwise, seconds == 8, so reset it to 0

            # do a delay using hardware timer        
            delay:           
                # to simulate 0.01 s, we need 1 * 10^6 cycles on our 100 MHz hardware timer
                # 1 * 10^6 = 1 000 000 = 0x000f 4240

                # load lower 16 bits (0x4240) of that hex into counter-start-low
                li s5, 0x4240
                sw s5, 8(s4)

                # load higher 16 bits (0x000f) of that hex into counter-start-high
                li s5, 0x000f
                sw s5, 0xc(s4)

                # load 1 into START (bit 2 of control reg) so timer starts
                li s5, 0b0100
                sw s5, 4(s4)

                # poll TO (bit 0 of status reg) (s6)
                poll_loop:
                    lw s6, (s4)
                    andi s6, s6, 0b0001 # clear all bits except bit 0 to check TO (timeout) status
                    beqz s6, poll_loop  # if timeout status is still 0, continue to poll

                    # we get here when timeout status == 1, indicating end of delay loop

                    # turn off START (bit 2 in control register) first
                    # this is to ensure timer doesn't run until we explicitly start it again
                    li s5, 0b0000
                    sw s5, 4(s4)

                    # then reset timeout status (bit 0 of status reg) to 0 by putting a 0 in
                    li s5, 0b0000
                    sw s5, (s4)

                    # jump back to main loop
                    j loop
