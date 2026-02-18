# Program to Count the number of 1's and Zeroes in a sequence of 32-bit words, and determines the largest of each
# Will display the lower 10 bits of LargestOnes and LargestZeroes on LEDs

.equ LEDs, 0xff200000

.global _start
_start:
# register contents
# a0: TEST_NUM[i], where i is current index we're on
# a1: indicator used by time_delay to know to jump to display_largest_ones or display_largest_zeroes next (a1 == 1 -> jump to display_largest ones next, and similar for a1 == 0)
# s0: memory address of LEDs
# s1: counter used in time_delay
# t0: number of 1's in TEST_NUM[i], where i is the current index we're on
# t1: &TEST_NUM[i], where i is current index we're on
# t2: largest number of 1's seen so far
# t3: number of 0's in TEST_NUM[i], where i is the current index we're on
# t4: memory address of LargestZeroes
# t5: memory address of LargestOnes
# t6: largest number of 0's seen so far 

	la t1, TEST_NUM     # t1 initialized to &TEST_NUM[0]
    lw a0, (t1)         # a0 = TEST_NUM[0]
    li t2, 0            # initialize t2 = 0
    li t6, 0            # initialize t6 = 0
    la sp, 0x20000      # initialize stack pointer to be at 0x20000

    # loop through TEST_NUM
    main_loop:
        beqz a0, main_end   # if a0 == 0, then we've analyzed all numbers in TEST_NUM
        
        # call ONES subroutine to find number of 1's in word 
        # parameter a0: word in TEST_NUM investigating
        # returns a0: the number of 1's in word
        jal ra, ONES        # store return address into ra and jump to ONES
        
        mv t0, a0           # a0 stores number of 1's in word - move this to t0

        # call ONES subroutine to find number of 0's in word
        lw a0, (t1)               # a0 = TEST_NUM[i] to set up for ONES call
        xori a0, a0, 0xffffffff # a0 = (a0 xor 0xffffffff) to flip all bits in a0
        # call ONES
        # parameter a0: word in TEST_NUM investigating
        # returns a0: the number of 1's in modified word (number of 0's in original word)
        call ONES           # stores return address into ra and jump to ONES
        
        mv t3, a0           # a0 now stores number of 0's in original word TEST_NUM[i] - move this to t3

       # increment t1 & set up a0 for next iteration
        addi t1, t1, 4      # increment t1 by 4 so it refers to next memory address of TEST_NUM array
        lw a0, (t1)         # a0 refers to next value in TEST_NUM array
        
        # REMOVED THIS PORTION
        # # if number of 1's in current word (t0) <= max number of 1's (t2), jump to main_loop
        # ble t0, t2, main_loop        

        # # otherwise number of 1's in current word (t0) > max number of 1's (t2)
        # mv t2, t0           # update new largest number of 1's

        # TOD0: update logic to correctly update max ones and max zeroes
        # if number of 1's in current word (t0) <= max number of 1's (t2), no need to update max 1's (skip to next line)
        ble t0, t2, check_max_zeroes
        # otherwise, t0 > t2, so update t2
        mv t2, t0

        check_max_zeroes:
            # if number of 0's in current word (t3) <= max number of 0's (t6), no need to update max 0's (jump back to loop)
            ble t3, t6, main_loop
            # otherwise, t3 > t6, so update t6
            mv t6, t3    

        j main_loop

    main_end:
        # store largest number of 1's (t2) into LargestOnes
        la t5, LargestOnes  # load memory address of LargestOnes into t5
        sw t2, (t5)

        # store largest number of 0's (t6) into LargestZeroes
        la t4, LargestZeroes
        sw t6, (t4)

        # LED DISPLAY CODE
        la s0, LEDs     # s0 = memory address of LEDs

        # store largest number of 1's (t2) into LEDs
        display_largest_ones:
            sw t2, (s0)
            li a1, 0        # a1 == 0 indicates time_delay should go to display_largest_zeroes next
            j time_delay

        # store largest number of 0's (t6) into LEDs
        display_largest_zeroes:
            sw t6, (s0)
            li a1, 1        # a1 == 1 indicates time_delay should go to display_largest_ones next
            j time_delay

        # provides a time delay so LEDs can remain on for some time
        # parameter: a1 - indicates whether to display largest 1's or largest 0's on LEDs next
        time_delay:
            li s1, 2500000

            count_down:
                # if s1 != 0, keep subtracting 1
                beqz s1, determine_next_display 
                addi s1, s1, -1
                j count_down

            determine_next_display:
                # if a1 == 0, jump to display_largest_zeroes
                beqz a1, display_largest_zeroes 
                # otherwise, a1 == 1, jump to display_largest_ones
                j display_largest_ones

# subroutine ONES (only register a0 modified - all other registers maintained via stack)

# parameters
# a0: 32-bit word we are counting the number of 1's in

# returns
# a0: count of 1's in original 32-bit word

# register contents
# t1: count of 1's in word
# t2: loop variable
# t3: bit mask to examine an index of word
# t4: value of bit at a specific index of word

ONES:
    # push registers in order t1, t2, t3, t4 to stack
    addi sp, sp, -4
    sw t1, (sp)
    addi sp, sp, -4
    sw t2, (sp)
    addi sp, sp, -4
    sw t3, (sp)
    addi sp, sp, -4
    sw t4, (sp)

    li t1, 0            # initialize count of 1's to 0
    li t2, 31           # initialize loop variable to 31. Will also act as which index we are examining for InputWord

    loop:
        blt t2, zero, end_loop  # if loop variable t2 < 0, end loop and go to end_loop

        # otherwise, t2 >= 0. Now examine index t2 of InputWord

        # create bit mask with 1 at index t2
        li t3, 1        # initialize bit mask to be 1
        sll t3, t3, t2  # shift 1 t2 to the left

        # get bit value at index t2 of InputWord
        and t4, t3, a0  # and bit mask with InputWord to get the bit value at index t2, store into t4
        srl t4, t4, t2  # shift result by index t2 to the right to get bit value at index 0 (so t4 will be value 0 or 1)

        # add the value of bit at specific index to count of 1's
        add t1, t1, t4

        addi t2, t2, -1 # decrement loop variable by 1

        j loop          # loop 

    end_loop:
        mv a0, t1       # store count of 1's (t1) into a0

        # pop registers in order t4, t3, t2, t1 from stack
        lw t4, (sp)
        addi sp, sp, 4
        lw t3, (sp)
        addi sp, sp, 4
        lw t2, (sp)
        addi sp, sp, 4
        lw t1, (sp)
        addi sp, sp, 4

        jr ra           # jump to where function was called

.data
TEST_NUM:   .word 0x4a01fead, 0xF677D671,0xDC9758D5,0xEBBD45D2,0x8059519D
            .word 0x76D8F0D2, 0xB98C9BB5, 0xD7EC3A9E, 0xD9BADC01, 0x89B377CD
            .word 0  # end of list 

LargestOnes: .word 0
LargestZeroes: .word 0