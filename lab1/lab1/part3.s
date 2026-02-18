.global _start

.equ LEDs, 0xff200000

_start:
	
# t0: counter
# t1: memory address of LEDs
# s1: sum

li t0, 30	# initialize counter to 30
li s1, 0	# initialize sum to 0

loop:
	beq t0, zero, display	# if counter is at 0, jump to done
	add s1, s1, t0			# otherwise, add the counter to our sum
	addi t0, t0, -1			# decrement counter by 1
	j loop					# loop again

# display sum s1 onto LEDs
display:
	la t1, LEDs
	sw s1, (t1)

# infinite loop
done:
	j done	# infinite loop to end program