.global _start

.equ KEY, 0xff200050
.equ LED, 0xff200000

# register contents:
# t0: memory address for key
# t1: memory address for led
# t2: contents of data register for key
# t3: key index (which key is pressed - 0, 1, 2, or 3)
# t4: bit mask to identify which key pressed
# t5: key-check register used to check which key was pressed (to enter correct key-press behaviour)
# t6: number on LEDs
# s0: min or max value for number on LEDs (is 1 for key_2 press for min, is 15 for key_1 press for max)
# s1: blanked-prior indicator. If 1, indicates key_3 was pressed before to blank LEDs. 
#     Used to indicate modified functionality for key_1, key_2. If 0, then proceed normally. 
_start:
    la t0, KEY  # t0 <- memory address of key
    la t1, LED  # t1 <- memory address of LED

main:
    call check_press

    # now a0 holds which key was pressed and released

    li t5, 0            # key-check = 0

    # if key pressed == 0
    beq a0, t5, key_0

    li t5, 1            # key-check = 1

    # if key pressed == 1
    beq a0, t5, key_1

    li t5, 2            # key-check = 2

    # if key pressed == 2
    beq a0, t5, key_2

    li t5, 3            # key-check = 3

    # if key pressed == 3
    beq a0, t5, key_3

    j done

# when key_0 is pressed display 1 on LEDs    
key_0:
    li t6, 1    # number to load onto LEDs is 1
    sw t6, (t1) # display 1 on LEDs

    li s1, 0    # reset blanked-prior-indicator (s1) to 0

    j main

# when key_1 is pressed, increment number (t6) on LEDs until 15 (does nothing when it reaches 15)
# if we blanked-prior, then display 1 onto LEDs
key_1:
    # if blanked-prior indicator (s1) is 0, jump to normal functionality
    beqz s1, normal_key_1

    # otherwise, s1 == 1 so we've blanked on previous button press-and-release
    # jump to key_0 to reset number to 1 and display onto LEDs.
    # key_0 will reset blanked-prior indicator and jump to main
    j key_0

    # normal functionality
    normal_key_1:
    li s0, 15           # load 15 into s0 to set a max for number
    beq t6, s0, main    # if t6 == 15, do nothing and go back to main

    addi t6, t6, 1      # otherwise, increment number by 1
    sw t6, (t1)         # display number on LEDs

    j main

# when key_2 is pressed, decrement number (t6) on LEDs until 1 (does nothing when it reaches 1)
# if we blanked-prior, then display 1 onto LEDS
key_2:
    # if blanked-prior indicator (s1) is 0, jump to normal functionality
    beqz s1, normal_key_2

    # otherwise, s1 == 1 so we've blanked on previous button press-and-release
    # jump to key_0 to reset number to 1 and display onto LEDs.
    # key_0 will reset blanked-prior indicator and jump to main
    j key_0

    # normal functionality
    normal_key_2:
    li s0, 1            # load 1 into s0 to set a min for number
    beq t6, s0, main    # if t6 == 1, do nothing and go back to main

    addi t6, t6, -1     # otherwise, decrement number by 1
    sw t6, (t1)         # display number on LEDs

    j main

# when key_3 is pressed, resets LEDs to blank state
# Any other key press-and-release will display a 1 again 
# Use s1 as indicator that we've just cleared.
key_3:
    li t6, 0            # set number to be 0
    sw t6, (t1)         # display number on LEDs

    # use s1 as an indicator 
    li s1, 1

    j main

# end loop    
done:
    j done

# subroutine to check for a key press and release.
# return values
#   a0: key which was pressed and released (0, 1, 2, or 3)
check_press:
    lw t2, (t0) # load data register for key

    # if no keys have been pressed, loop back
    beqz t2, check_press    

    # otherwise, some key has been pressed
    # identify the key using a loop

    li t3, 0    # initialize key index to 0
    li t4, 1    # initialize bit mask to 0b0001

    identify_key_loop:
    # if contents of data register is value in bitmask, then jump to found_key
    beq t2, t4, found_key
    # otherwise, key not found
    addi t3, t3, 1  # increase key index by 1
    sll t4, t4, 1   # left shift bit mask by 1
    j identify_key_loop


    found_key:
    # the key index stored in t3
    # the bit mask for key stored in t4

    # waiting for key to be released
    key_release:
        lw t2, (t0)                 # store updated key press into t2
        bne t2, zero, key_release   # as long as current key press is not 0, loop back to key_release

    # now all keys have been released

    mv a0, t3   # move key index (t3) into a0
        
    ret 

    

