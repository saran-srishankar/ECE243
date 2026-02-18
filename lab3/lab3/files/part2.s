# Program to Count the number of 1's in a 32-bit word, located at InputWord

# register contents
# a0: value of InputWord
# t5: memory address of Answer

.global _start
_start:
	
	lw a0, InputWord    # store value of input word into a0
    
    jal ra, ONES        # store return address into ra and jump to ONES

    store_result:
        # store count of 1's (a0) into Answer
        la t5, Answer   # load memory address of Answer into t5
        sw a0, (t5)

        j stop

    stop: j stop

# subroutine ONES

# parameters
# a0: 32-bit word we are counting the number of 1's in

# returns
# a0: count of 1's in original 32-bit word

# register contents
# t1: count of 1's in InputWord
# t2: loop variable
# t3: bit mask to examine an index of InputWord
# t4: value of bit at a specific index of InputWord

ONES:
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
        jr ra           # jump to where function was called

.data
InputWord: .word 0x4a01fead

Answer: .word 0