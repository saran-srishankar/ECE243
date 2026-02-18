/*	The code below is a 'main program' followed by a subroutine to display a four-bit quantity as a hex digits (from 0 to F) 
    on one of the six HEX 7-segment displays on the DE1_SoC.

	Use switches to set up your numbers and then use key to request LED to update.

	Use SW[3:0] to choose hex digit.
	Turn SW[4] on to clear a hex display.
	Use SW[9:7] to choose hex display.

	Use KEY[0] to update the LEDs.
*/

.equ HEX_BASE1, 0xff200020
.equ HEX_BASE2, 0xff200030
.equ KEY_BASE, 	0Xff200050
.equ SWITCHES,	0xff200040

li sp, 0x20000    # set up stack pointer

#Your code Here:

# register contents:
# t0: memory address for KEY_BASE
# t1: memory address for SWITCHES
# a0
# a1

# initialize 
la t0, KEY_BASE	# load memory address for KEY
la t1, SWITCHES	# load memory address for SWITCHES

# 
POLL_KEY_0:
			call GET_EDGE_CAPTURE_KEY_0	# call function to get value of edge-capture register for KEY[0]
			
			# edge-capture value store in a0 now

			beqz a0, POLL_KEY_0			# if edge-capture is 0, poll again

			# otherwise, a0 == 1, so KEY_0 pressed and released. 
			
			# store 1 into KEY[0] edge-capture register to reset it
			li a1, 1
			sw a1, 12(t0)  				# edge-capture register offset by 12 from KEY_BASE

			# prepare arguments for HEX_DISP subroutine call to update hex display

			lw a0, (t1)					# load value for SWITCHES

			andi a0, a0, 0b001111111111	# clear all bits except bits 0 - 9 (which represent the values of the switches)
			
			# SW[9:7] represent which hex to display on. Get this set up in a1
			srli a1, a0, 7				# logical right shift value of switches by 7
			
			# SW[4:0] set up in a0
			andi a0, a0, 0b00011111		# clear all bits except bits 0 - 4

			# push t0, t1 into stack before call
			addi sp, sp, -8
			sw t0, 4(sp)
			sw t1, (sp)

			# call HEX_DISP subroutine
			call HEX_DISP

			# pop t1, t0 from stack
			lw t1, (sp)
			lw t0, 4(sp)
			addi sp, sp, 8

			j POLL_KEY_0


# SUBROUTINES

# Subroutine to get the edge-capture value for KEY[0] (to determine whether it was pressed and released) 
/*  Parameters: None

	Return values: a0 = edge-capture value for KEY[0]
*/
GET_EDGE_CAPTURE_KEY_0:
			lw a0, 12(t0)	# offset KEY_BASE by 12 to read edge-capture register for keys
			andi a0, a0, 1	# clear all bits except bit 0 (we only want edge-capture for KEY[0])
			ret

# Subroutine to display hex digit on display
/*	Parameters: a0: The low-order 4 bits contain the digit to be displayed.
					If bit 4 is a one, then the display should be blanked.
				a1: The low order 3 bits say which HEX display number 0-5 to put the digit on.
	
	Returns: a0 = bit pattern that is written to HEX display
 */
HEX_DISP:   
			addi sp, sp, -16	# store the 4 registers being used in this subroutine on the stack
			sw s0,0(sp)
			sw s1,0x4(sp)
			sw s2,0x8(sp)
			sw s3,0xC(sp)

			la		s0, BIT_CODES         	# starting address of the bit codes
			andi	s1, a0, 0x10	       	# get bit 4 of the input into s1 (blank indicator)
			beq     s1, zero, not_blank 	# if blank indicator is off, display is not blank
			mv      s2, zero				# if blank indicator is on, display is blank
			j       DO_DISP
not_blank:  andi    a0, a0, 0x0f	   	# a0 now stores the number to display (least significant 4 bits)
            add     a0, a0, s0        	# add the offset to the bit codes
            lb      s2, 0(a0)         	# index into the bit codes

#Display it on the target HEX display
DO_DISP:    
			la       s0, HEX_BASE1			# load address of HEX_BASE1
			li       s1,  4				
			blt      a1,s1, FIRST_SET      	# if hex to display on is less than 4, go to FIRST_SET (hex4 and hex 5 are on 0xff200030)
			sub      a1, a1, s1            	# otherwise, we display on hex4 or hex5. We need to adjust the shift
			addi     s0, s0, 0x0010        	# we also need to adjust the address
FIRST_SET:
			slli     a1, a1, 3             	# hex*8 shift is needed
			addi     s3, zero, 0xff        	# create bit mask so other values are not corrupted
			sll      s3, s3, a1 
			li     	 a0, -1
			xor      s3, s3, a0  
    		sll      a0, s2, a1            # shift the hex code we want to write
			lw    	 a1, 0(s0)             # read current value       
			and      a1, a1, s3            # and it with the mask to clear the target hex
			or       a1, a1, a0	           # or with the hex code
			sw    	 a1, 0(s0)		       # store back
END:			
			mv 		 a0, s2				   # put bit pattern on return register
			
			lw s0,0(sp)			# restore those same 4 registers from the stack.
			lw s1,0x4(sp)
			lw s2,0x8(sp)
			lw s3,0xC(sp)
			addi sp, sp, 16
			ret


.data
BIT_CODES:  .byte     0b00111111, 0b00000110, 0b01011011, 0b01001111
			.byte     0b01100110, 0b01101101, 0b01111101, 0b00000111
			.byte     0b01111111, 0b01100111, 0b01110111, 0b01111100
			.byte     0b00111001, 0b01011110, 0b01111001, 0b01110001

            .end
			
