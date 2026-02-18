.global _start

.equ HEX_BASE1, 0xff200020
.equ PUSH_BUTTON, 0xFF200050

# register contents:
# a0: used for intermediate calculations
# t0: memory address for keys
_start:
    # Initialize the stack pointer
    la sp, 0x20000

    # Turn off interrupts in case an interrupt is called before correct set up
    csrci mstatus, 0b01000       # Set bit 3 (MIE) of mstatus to 0.

    #activate interrupts from IRQ18 (Pushbuttons) - set bit 18 of MIE register to 1
    li a0, 1
    slli a0, a0, 18             # a0 has 1 in bit 18, 0's everywhere else
    csrs mie, a0

    #Set the mtvec register to be the interrupt_handler location
    la a0, interrupt_handler
    csrw mtvec, a0

    # clear edge-capture registers for KEY[3:0] by storing 1's into bits 0-3 of edge-capture
    la t0, PUSH_BUTTON
    li a0, 0b01111
    sw a0, 12(t0)

    # turn on interrupt-mask bits for KEY[3:0] to enable interrupts from pushing keys
    sw a0, 8(t0)

    # enable MIE bit 3 in the mstatus register
    csrsi mstatus, 0b01000

    IDLE: j IDLE #Infinite loop while waiting on interrupt

interrupt_handler:
    # push ra, s1, s0 onto stack
	addi sp, sp, -12	
	sw s0, 0(sp)
	sw s1, 4(sp)
	sw ra, 8(sp)
	
    # read mcause control status register
	csrr s1, mcause

    # clear bit 31 (most significant bit) of mcause
	li s0, 0x7FFFFFFF  
	and s1, s1, s0

    # check to see if the cause of the interrupt was due to key press
	li  s0,18
	bne s1, s0, end_interrupt
	
    # if so call KEY_ISR

    # TODO: protect registers
    # push t0 to stack (ra already saved above)
    addi sp, sp, -4
    sw t0, (sp)

	jal KEY_ISR 

    # TODO: pop registers from stack that we protect KEY_ISR from
    # pop t0 from stack
    lw t0, (sp)
    addi sp, sp, 4
	
	end_interrupt:
        # pop s0, s1, ra from stack
        lw s0, 0(sp)
        lw s1, 4(sp)
        lw ra, 8(sp)
        addi sp, sp, 12

    # end of interrupt_handler	
    mret

/*  Subroutine to handle key interrupt service routine.
    
    Pre-conditions: a key has been pressed and released.
    Parameters: None	
	Returns: None
    registers modified: a0, a1 
*/
KEY_ISR:  
    # identify which key k (0, 1, 2, or 3) pressed
    # no arguments for WHICH_KEY_PRESSED
    # The subroutine will reset edge-capture reg

    # push a0, a1, t1, t2, t3, t4, t5, ra to stack
    addi sp, sp, -32
    sw a0, 28(sp)
    sw a1, 24(sp)
    sw t1, 20(sp)
    sw t2, 16(sp)
    sw t3, 12(sp)
    sw t4, 8(sp)
    sw t5, 4(sp)
    sw ra, (sp)

    call WHICH_KEY_PRESSED
    # the subroutine WHICH_KEY_PRESSED returns values in a0, a1

    # a0: argument already set up for call from WHICH_KEY_PRESSED
    call HEX_DISP_PREP
    # subroutine returns values in a0, a1
   
    # a0, a1 set up for HEX_DISP call from HEX_DISP_PREP
    call HEX_DISP
    # subroutine returns value in a0

    # pop ra, t5, t4, t3, t2, t1, a1, a0 from stack
    lw ra, (sp)
    lw t5, 4(sp)
    lw t4, 8(sp)
    lw t3, 12(sp)
    lw t2, 16(sp)
    lw t1, 20(sp)
    lw a1, 24(sp)
    lw a0, 28(sp)
    addi sp, sp, 32
    
    ret

/*	Subroutine to identify which key (0, 1, 2, or 3) is pressed and released.
    Will reset edge-capture register of key pressed as well.

    Pre-conditions: a key has been pressed and released.
    Parameters: None	
	Returns: a0 = which key is pressed
             a1 = bit mask for that key (ie. for key 2, 0b0100)

    registers modified:
    t1: value of edge-capture registers
    t2: which key was pressed (0, 1, 2, or 3)
    t3: bit mask for comparisons to figure out which key was pressed
        so if we are checking for key 2, then t3 == 0b0100
    a0, a1: return values (see above)
 */
WHICH_KEY_PRESSED:
    # get edge-capture register values
    lw t1, 12(t0)

    li t2, 3            # initialize which key was pressed with 3
    li t3, 1            # initialize bit mask
    sll t3, t3, t2      # bit mask now has 1 in bit 3, 0's elsewhere

    which_key_loop:
        # if value of edge-capture reg == bit mask, we found the key, so we found it  
        beq t1, t3, return_key

        # otherwise, decrement t2
        addi t2, t2, -1

        # update bit mask for the new key we are checking
        li t3, 1            # initialize bit mask
        sll t3, t3, t2      # bit mask now has 1 in bit of key we are checking

        j which_key_loop

    return_key:
        # reset key that was pressed by storing 1 into corresponding bit of edge-capture reg
        # note: bit mask holds the 1 in the right bit
        sw t3, 12(t0)

        # load which key was pressed into a0
        mv a0, t2

        # load bitmask into a1
        mv a1, t3
    
    ret

/*  Subroutine to prepare a call to HEX_DISP.
    It will take into consideration whether the hex display specified by key press was 
    blank before or not and will prepare the right argument values for a0, a1 accordingly.

    Parameters: a0 = which key was pressed (0, 1, 2, or 3)

    Returns: a0: argument for HEX_DISP
             a1: argument for HEX_DISP

    registers modified:
    t4: memory address for HEXES_ON
    t5: holds indicator for whether the hex display corresponding to key pressed is on or off
    a0, a1: See return values
*/
HEX_DISP_PREP: 
    la t4, HEXES_ON         # load memory address for HEXES_ON

    # add which key was pressed to address for HEXES_ON
    add t4, t4, a0          
    # t4 now points to byte of indicator for hex corresponding to the key
    # indicator is off (0) or on (1)
    
    lb t5, (t4)             # load indicator for the specific key pressed

    # if indicator is 0, then we display the key pressed onto display 
    bnez t5, led_on
    # set up a0, a1 for HEX_DISP call
        # a0 (number to display) = key pressed (already set)
        mv a1, a0           # a1 (which hex to display on) = key pressed
        j change_indicator  

    # if indicator is 1, then we need to turn the led off. 
    led_on:
    # set up a0, a1 for HEX_DISP call
        mv a1, a0           # a1 (which hex to display on) = key pressed
        li a0, 0b10000      # a0 having bit 4 on indicates to blank the LED

    # change indicator for corresponding hex display and store it
    change_indicator:
        xori t5, t5, 1      # flip bit 0 of indicator
        sb t5, (t4)         # store it back into correct index of HEXES_ON 

    ret 

/*	Subroutine to display hex digit on display

    Parameters: a0: The low-order 4 bits contain the digit to be displayed.
					If bit 4 is a one, then the display should be blanked.
				a1: The low order 3 bits say which HEX display number 0-5 to put the digit on.
	
	Returns: a0 = bit pattern that is written to HEX display

    Registers modified: a0, a1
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

    # Display it on the target HEX display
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
# HEXES_ON is an array of 4 bytes.
#   Each used to indicate whether HEX[3:0] are on or off (0 indicates off)
HEXES_ON:   .byte   0x0, 0x0, 0x0, 0x0

# BIT_CODES used to display hex digits on hex display
BIT_CODES:  .byte   0b00111111, 0b00000110, 0b01011011, 0b01001111
			.byte   0b01100110, 0b01101101, 0b01111101, 0b00000111
			.byte   0b01111111, 0b01100111, 0b01110111, 0b01111100
			.byte   0b00111001, 0b01011110, 0b01111001, 0b01110001
            .end