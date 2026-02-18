#define LED_BASE 0xff200000
#define KEY_BASE 0xff200050

/*  Turn on LEDs by pressing key 0. 
    Turn off LEDs by pressing key 1.
*/

int main() {
    // pointers to led and key
    volatile int *led_ptr = (int *)LED_BASE;
    volatile int *key_ptr = (int *)KEY_BASE;

    // used to store value of edge-capture reg
    int edge_capture;

    // clear edge-capture reg
    *(key_ptr + 3) = 0b1111;

    while(1) {
        // get value of edge-capture reg
        edge_capture = *(key_ptr + 3);

        // if key 0 pressed and released, turn on leds
        if ((edge_capture & 1) == 1) {
            // store 1's in bits 0 to 9 of leds
            *led_ptr = 0x3ff;

            // reset edge_capture reg
            *(key_ptr + 3) = 0b1;
        }
        // elif key 1 pressed and released, turn off leds
        else if ((edge_capture & 0b10) == 0b10) {
            // store 0's in bits 0 to 9 of leds
            *led_ptr = 0x0;

            // reset edge_capture reg
            *(key_ptr + 3) = 0b10;
        }
    }

    return 0;
}