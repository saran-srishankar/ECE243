/* Interrupt-driven program
When key 1 is pressed and released, cause an interrupt.
Toggle LED 3 each time (on and off).
*/

.global _start

_start:

.equ LED, 0xff200000
.equ PUSH, 0xff200050

la sp, 0x20000              # initialize stack pointer

# clear bit 3 of mstatus register, which is MIE (machine interrupt enable)
# this ensures any interrupt that occurs won't interrupt our program
csrci mstatus, 0b1000       

# register contents:
# a0: used for intermediate calculations
# t0: address of LED
# t1: address of push buttons
la t0, LED
la t1, PUSH

# Now enable interrupt from key 1 by writing a 1 into bit 1 of interrupt mask
# When edge-capture bit for key 1 changes to a 1, this will now request an interrupt along line IRQ18
li a0, 0b0010
sw a0, 8(t1)
# clear edge-capture bit for key 1 in case it was on
sw a0, 12(t1)

# Now enable IRQ18 to be turned on in processor
# This enables interrupts from KEYS to be heard from processor
li a0, 1
slli a0, a0, 18
csrs mie, a0

# load address of interrupt-handler into mtvec, so when interrupt happens, cpu knows where to go
la a0, interrupt_handler
csrw mtvec, a0

# enable MIE bit of mstatus to now enable interrupts again
csrsi mstatus, 0b1000

# in main program, just store 1 into s0, and 2 into s1
main:
    li s0, 1
    li s1, 2
    j main

# processor will execute this code when interrupt from keys happen
interrupt_handler:
    # push ra, t1, t0 onto stack
    addi sp, sp, -12
    sw ra, 8(sp)
    sw t1, 4(sp)
    sw t0, (sp)

    # read mcause into t1
    csrr t1, mcause

    # We know the cause of trap is an interrupt (as opposed to an exception), so clear bit 31 to 0
    li t0, 0x7fffffff
    and t1, t1, t0

    # code in mcause should be 18 - if not, end interrupt-handling
    li t0, 18
    bne t1, t0, end_interrupt

    # otherwise, we know mcause is 18. call the key interrupt service routine (ISR)
    call KEY_ISR

    end_interrupt:
        # pop t0, t1, ra from stack
        lw t0, (sp)
        lw t1, 4(sp)
        lw ra, 8(sp)
        addi sp, sp, 12

        # mret changes program counter to value stored in mepc (program will return to where we left off)
        # will also change MIE bit in mstatus back to 1 (re-enabling interrupts)
        mret

# key interrupt service routine
KEY_ISR:

    # check if key 1 was the one that was pressed. If not, return
    la t1, PUSH
    lw t0, 12(t1)
    andi t0, t0, 0b0010
    bnez t0, key_1_pushed

    # we get here if t0 == 0, so we should return since key 1 was not pressed
    ret

    # we get here if key 1 was pressed
    key_1_pushed:
        # Store 1 into edge-capture register to clear key 1, since it was pressed and released
        # note: t0 == 0b0010, so we can just store this into the edge-capture reg to clear
        sw t0, 12(t1)
                
        # Toggle led 3

        la t1, LED

        # read leds
        lw t0, (t1)

        # flip bit 3 of leds
        xori t0, t0, 0b1000

        # store back into led
        sw t0, (t1)

        ret
