.global _start
_start:

# Register assignment
# s0: target student number being searched
# s3: grade of the person with the student number, -1 if not found

# t0: memory address of current index we're checking in Snumbers
# t1: index of Snumbers we are currently checking
# t2: value of Snumbers at current index (current student number)
# t3: memory address of result
# t4: memory address of Grades[0]

li s0, 718293

# Your code goes below this line and above iloop

la t0, Snumbers # initialize t0 to memory address of 0th element of Snumbers

li t1, 0        # initialize t1 to be index 0

lw t2, (t0)     # load Snumbers[0] into t2

la t3, result   # load address of result into t3

loop:
        # if current student number is 0, we have traversed Snumbers entirely. Jump to finished
        beq t2, zero, finished

        # otherwise, current student number != 0, so is a valid student number

        # check current student number with our target

        # if current student number == target, jump to found_student
        beq t2, s0, found_student

        # otherwise, student number != target.

        # increment t0, t1, load next value into t2, and loop back.

        addi t0, t0, 4  # adding 4 to t0 so it refers to memory address of next element of array
        addi t1, t1, 1  # increment t1 (index of array) by 1
        lw t2, (t0)     # load next value in array into t2

        j loop

# Use t1 (current index) to find corresponding grade, load into result, and end program.
found_student:
        # t1 refers to index where student number was found. We want to know the grade stored at Grades[t1]

        la t4, Grades   # load memory address of Grades[0] into t4
        slli t1, t1, 2  # multiply t1 by 4
        add t4, t4, t1  # add t1 to t4. Now t4 refers to memory address of grade we're looking for

        lw s3, (t4)     # load grade into s3
        sw s3, (t3)     # load s3 into result in memory

        j iloop         # jump to end of program

# Enter `finished` when we traversed Snumbers entirely and didn't find student number.
# Store -1 as student grade and jump to end.
finished:
        li s3, -1       # load -1 into s3 (student grade)
        sw s3, (t3)     # store s3 (student grade) into result

        j iloop         # jump to end of program

# End program loop
iloop: 
        j iloop

# MEMORY ASSIGNMENT

# result should hold the grade of the student number put into s0, or
# -1 if the student number isn't found
result: .word 0
		
# Snumbers is the "array," terminated by a zero of the student numbers 
Snumbers:       .word 10392584, 423195, 644370, 496059, 296800
                .word 265133, 68943, 718293, 315950, 785519
                .word 982966, 345018, 220809, 369328, 935042
                .word 467872, 887795, 681936, 0

# Grades is the corresponding "array" with the grades, in the same order
Grades: .word 99, 68, 90, 85, 91
        .word 67, 80, 66, 95, 91
        .word 91, 99, 76, 68, 69
        .word 93, 90, 72