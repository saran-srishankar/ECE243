.global _start

_start:

# register usage
# s0: address of result
# t0: loop variable
# t1: address of number we are currently examining in array numbers
# t2: smallest number seen so far in array
# t3: number we are currently examining in array

la s0, result   # s0 = memory address of result

lw t0, 4(s0)    # t0 = n

la t1, numbers  # t1 = memory address of 0th element in numbers array

lw t2, (t1)     # t2 = numbers[0]; initialize min number seen to be 0th element in array

# loop invariant: at the beginning of each loop we will have
# - t0 (loop variable)
# - t1 (address of number in array)
# corresponding to previous element in loop. Incrementing t0 and t1 required before processing data. 
loop:

    addi t0, t0, -1     # t0 -= 1

    addi t1, t1, 4      # t1 += 4; 

    # Now t0 (loop variable) and t1 (address in array) correspond to current iteration

    beqz t0, finished   # when t0 == 0, go to finished

    lw t3, (t1)         # otherwise, t0 > 0. Get the current value in array

    bge t3, t2, loop    # if t3 (current val) >= t2 (min val seen so far), loop back again

    mv t2, t3           # otherwise, t3 (current val) < t2 (min val seen so far), so update t2
                        # t2 = t3

    j loop

finished:
    sw t2, (s0) # store t2 (max value) into return value

end:
    j end

.data

result: .word   0
n:      .word   15
numbers:.word   4, 5, 3, 6, 1
        .word   8, 2, 14, 15, 13
        .word   16, 11, 18, 12, 9 
