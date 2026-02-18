# attempting to rewrite the hardware timer, but the cont bit is off
# will manually restart the timer in the timer-interrupt-service-routine

.global _start
_start:

    .equ KEY, 0xff200050
	.equ LED,  0xFF200000
	.equ TIMER, 0xFF202000

    la sp, 0x20000              # set up the stack pointer

    # Disable interrupts in processor while setting up:
    # clear MIE (bit 3) of mstatus register
    csrci mstatus, 0b01000

	
    # push t0 to stack (CONFIG_TIMER uses it)
    addi sp, sp, -4
    sw t0, (sp)

	jal    CONFIG_TIMER         # configure the timer and enable interrupts

    # pop t0 from stack
    lw t0, (sp)
    addi sp, sp, 4


    # push t0 to stack (CONFIG_KEYS uses it)
    addi sp, sp, -4
    sw t0, (sp)

    jal    CONFIG_KEYS          # configure the KEYs port and enable interrupts

    # pop t0 from stack
    lw t0, (sp)
    addi sp, sp, 4

	
	/* Enable Interrupts in the NIOS V processor, and set up the address handling
	location to be the interrupt_handler subroutine */
    
    # set up mtvec to be interrupt_handler
    # This is where the machine will go when an interrupt occurs.
    la t0, interrupt_handler
    csrw mtvec, t0

    # turn on mie bit in mstatus reg to enable interrupts for processor
    csrsi mstatus, 0b01000
	
	la s0, LED
	la s1, COUNT
	
	LOOP:
		lw     s2, 0(s1)          # Get current count
		sw     s2, 0(s0)          # Store count in LED
	    j      LOOP


interrupt_handler:
    # register contents:
    #   t1: value in mcause reg
    #   s11: intermediate calculations

    # push ra, s11, t1 to stack (interrupt_handler modifies them)
    addi sp, sp, -12
    sw ra, 8(sp)
    sw s11, 4(sp)
    sw t1, (sp)

	# get value in mcause
    csrr t1, mcause

    # clear bit 31 (most significant bit) which will be a 1 because an interrupt has occurred
    li s11, 0x7fffffff
    and t1, t1, s11

    # mcause will be either:
    #   7 (timer interrupt)
    #   18 (key interrupt)
    # Call the corresponding interrupt service routine (ISR)
    li s11, 7
    bne t1, s11, key_interrupt_check    # if mcause value != 7, check if it's a key interrupt
        # otherwise, mcause value == 7, so it's a timer interrupt

        # push t0 to stack (modified by TIMER_ISR)
        addi sp, sp, -4
        sw t0, (sp)

        call TIMER_ISR

        # pop t0 from stack
        lw t0, (sp)
        addi sp, sp, 4

        j interrupt_checked

    key_interrupt_check:
        li s11, 18
        bne t1, s11, interrupt_checked  # if mcause value != 18, then we don't deal with it
        # otherwise, mcause value == 18, so it's key interrupt

        # push t0 to stack (modified by KEY_ISR)
        addi sp, sp, -4
        sw t0, (sp)

        call KEY_ISR

        # pop t0 from stack
        lw t0, (sp)
        addi sp, sp, 4

    interrupt_checked:
        # pop t1, s11, ra from stack
        lw t1, (sp)
        lw s11, 4(sp)
        lw ra, 8(sp)
        addi sp, sp, 12

        mret

/*  Interrupt service routine for timer. Called after timer goes for 0.25s and causes interrupt.
    Changes COUNT to COUNT + RUN, and loops COUNT back around from 255 to 0.
    Stores modified COUNT value back into memory.
    Also resets timeout bit in status register.

    registers modified: t0
*/
TIMER_ISR:
    # register contents:
    #   t0: memory address of COUNT, RUN
    #   s0: value of COUNT, and then COUNT + RUN
    #   s1: value of RUN
    #   s11: intermediate calculations

    # push s0, s1, s11 to stack
    addi sp, sp, -12
    sw s0, 8(sp)
    sw s1, 4(sp)
    sw s11, (sp)

    # load address of COUNT
    la t0, COUNT

    # get value of COUNT
    lw s0, (t0)

    # load address of RUN
    la t0, RUN
    
    # get value of RUN
    lw s1, (t0)

    # add COUNT + RUN
    add s0, s0, s1

    # if COUNT == 256, set COUNT to 0
    li s11, 256
    blt s0, s11, store_count    # if count < 256, directly store COUNT into memory
        # otherwise, count == 256, so we have to reset count to 0
        li s0, 0 
    
    # store COUNT back into memory
    store_count:
        la t0, COUNT
        sw s0, (t0)

    # display count onto led
    la t0, LED
    sw s0, (t0)

    # clear timeout (T0) (bit 0 of status reg of timer)
    # making sure to only clear bit 0
    la t0, TIMER
    lw s11, (t0)
    andi s11, s11, 0xfffffffe
    sw s11, (t0)

    # removed code for clearing timeout
    # li s11, 0
    # sw s11, (t0)

    # set STOP = 0 (bit 3 of control reg), START = 1 (bit 2), CONT = 0 (bit 1), ITO = 1 (bit 0)
    li s11, 0b0101
    sw s11, 4(t0)

    # pop s11, s1, s0 from stack
    lw s11, (sp)
    lw s1, 4(sp)
    lw s0, 8(sp)
    addi sp, sp, 12

    ret

/*  Toggle the value of RUN in memory. Also clear all edge-capture register values for keys.

    registers modified: t0
*/
KEY_ISR:
    # register contents:
    #   t0: memory address of RUN, KEY
    #   s0: value of RUN
    #   s11: intermediate calculations

    # push s0, s11 to stack
    addi sp, sp, -8
    sw s0, 4(sp)
    sw s11, (sp)

    # store address of RUN
    la t0, RUN

    # load value of RUN
    lw s0, (t0)

    # toggle value of RUN
    xori s0, s0, 1

    # store value of RUN
    sw s0, (t0)

    # reset edge-capture reg of all KEYS
    la t0, KEY
    li s11, 0b01111
    sw s11, 12(t0)

    # pop s11, s0 from stack
    lw s11, (sp)
    lw s0, 4(sp)
    addi sp, sp, 8

    ret

/*  Set up and start hardware timer to count 0.25s continuously. Every timeout enables an interrupt.
    Processor MIE register modified to acknowledge timer interrupts.
    
    registers modified: t0
*/
CONFIG_TIMER: 
    # register contents:
    #   t0: address for hardware timer
    #   s11: intermediate calculations

	# push s11 to stack
    addi sp, sp, -4
    sw s11, (sp)

    la t0, TIMER    # set up address for hardware timer

    # set timeout for timer (T0) to 0 (bit 0 of status reg)
    li s11, 0
    sw s11, (t0)

    # 0.25 s = 2.5 * 10^7 cycles on a 100 MHz clock
    # 2.5 * 10^7 = 0x017d7840

    # set low 16 bits of counter start value
    li s11, 0x7840
    sw s11, 8(t0)

    # set high 16 bits of counter start value
    li s11, 0x017d
    sw s11, 12(t0)

    # set START (bit 2 of control reg) to 1, CONT (bit 1) to 0, ITO (bit 0) to 1
    li s11, 0b0101
    sw s11, 4(t0)

    # turn on IRQ 7 line for processor to acknowledge interrupts from timer
    # this is the MTIE (machine timer interrupt enable) (bit 7 of MIE reg)
    li s11, 0b010000000
    csrs mie, s11

    # pop s11 from stack
    lw s11, (sp)
    addi sp, sp, 4

    ret

/*  Clear edge-capture registers and enable interrupts for all KEYS[3:0]. 
    Processor MIE register modified as well to acknowledge key interrupts.
    
    registers modified: t0
*/
CONFIG_KEYS: 
    # register contents:
    #   t0: address for KEY
    #   s11: intermediate calculations

    # push s11 to stack
    addi sp, sp, -4
    sw s11, (sp)

    la t0, KEY      # set up address for KEY

    # clear edge-capture reg for KEYS[3:0]
    li s11, 0b01111
    sw s11, 12(t0)

    # turn all bits on in interrupt mask reg for KEYS[3:0]
    # note: s11 is still 0b01111
    sw s11, 8(t0)

    # turn on IRQ 18 line for processor to acknowledge interrupts from keys
    # this is bit 18 of MIE reg
    li s11, 0x040000    # now s11 has 1 in bit 18, 0's elsewhere
    csrs mie, s11       # set bit 18 of mie reg

    # pop s11 from stack
    lw s11, (sp)
    addi sp, sp, 4

    ret

.data
/* Global variables */
.global  COUNT
COUNT:  .word    0x0            # used by timer

.global  RUN                    # used by pushbutton KEYs
RUN:    .word    0x1            # initial value to increment COUNT

.end
