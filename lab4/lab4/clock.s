# turn LED 0 on

# register contents:
# s1: seconds
# s2: hundredths of a second
# s3: s1 concatenated with s2 to display on LEDs
# s5: intermediate reg used for initializing hardware timer
# t0: address of LEDs
# t3: intermediate reg used for comparisons


li t0, 0xff200000   # t0 stores address of LEDs
li s1, 0            # set seconds to 0
li s2, 0            # set hundredths of second to 0

clock_loop:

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

# do a 0.01s delay using hardware timer        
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
        lw s6, 0(s4)
        andi s6, s6, 0b0001 # clear all bits except bit 0 to check TO (timeout) status
        beqz s6, poll_loop  # if timeout status is still 0, continue to poll

        # we get here when timeout status == 1, indicating end of delay loop

        # reset timeout status (bit 0 of status reg) to 0
        li s5, 0b0000
        sw s5, (s4)

        # jump back to main loop
        j clock_loop