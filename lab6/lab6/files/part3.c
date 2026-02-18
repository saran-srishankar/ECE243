/*  Program to create a square-wave and feed it into output audio FIFO.
    Can adjust the frequency of the square-wave using the switches.
    Frequency will be multiplied by 100 of the switch-value 
    (if switches read 2, then frequency will be 200 Hz)
*/

// SAMPLING_FREQ is number of samples per second
#define SAMPLING_FREQ 50000

// // INTERVAL_TIMER_FREQ is number of ticks per second on DE1-SOC interval timer
// #define INTERVAL_TIMER_FREQ 100000000

// // CYCLES_PER_SAMPLE is number of interval timer ticks per sample 
// #define CYCLES_PER_SAMPLE ((INTERVAL_TIMER_FREQ) / (SAMPLING_FREQ))

// HIGH is largest signed 24-bit number. Represents high value of square wave
#define HIGH 0x7fffff

// LOW is smallest signed 24-bit number. Represents low value of square wave
#define LOW -0x800000

// #define TIMER_BASE 0xff202000
#define SWITCH_BASE 0xff200040
#define AUDIO_BASE 0xff203040

int main() {
    // set up interval timer to count continuously
    // timer_setup();

    while (1) {
        // read value of switches
        int switches;
        read_switches(&switches);

        // depending on value of switches, calculate frequency of square wave
        // if switches read 1, then frequency will be 100 Hz
        int frequency = switches * 100;

        make_wave(frequency);
    }
}

// /*  timer_setup
//     Set up and start interval timer to continuously count down from CYCLES_PER_SAMPLE. */
// void timer_setup(void) {
//     volatile int *timer_ptr = (int *)(TIMER_BASE);

//     // load CYCLES_PER_SAMPLE into interval timer
//     int value = CYCLES_PER_SAMPLE;

//     int low_16 = value & 0xffff;            // low 16 bits
//     int high_16 = (value >> 16) & 0xffff;   // high 16 bits

//     *(timer_ptr + 2) = low_16;              // load low 16 bits into start value low reg
//     *(timer_ptr + 3) = high_16;             // load high 16 bits into start value high reg

//     // set START (bit 2) and CONT (bit 1) on in control reg of timer
//     *(timer_ptr + 1) = 0b0110;
// }

/*  read_switches
    Stores value of switches into `switches`.
*/
void read_switches(int *switches) {
    volatile int *switch_ptr = (int *)(SWITCH_BASE);

    *switches = *switch_ptr;
}

/*  make_wave
    Create one square-wave cycle

    freq: refers to the frequency of the wave generated
*/
void make_wave(int freq) {
    // calculate number of samples for one cycle of the square-wave
    int samples_per_cycle = (SAMPLING_FREQ) / freq;

    // load high samples, then low samples
    // split up the samples per cycle into two halves - one high and then one low
    load_samples(samples_per_cycle / 2, 1);
    load_samples(samples_per_cycle / 2, 0);
}

/*  load_samples
    Generate and load num_of_samples into output fifo.
    Will always wait for space to be available before loading into output fifo.
    
    num_of_samples: indicates num of samples to load into output fifo
    height: indicates value of sample (1 indicates high, 0 indicates low)*/
void load_samples(int num_of_samples, int height) {
    // ASSIGN VALUE
    int value;

    if (height == 0) {
        // height 0 indicates low value
        // value becomes smallest 24-bit signed sample
        value = (LOW);
    } else if (height == 1) {
        // height 1 indicates high value
        // value becomes largest 24-bit signed sample
        value = (HIGH);
    }

    // LOAD SAMPLES INTO OUTPUT FIFO
    int *audio_ptr = (int *)(AUDIO_BASE);
    int loaded = 0;     // measures how many samples we have loaded so far

    while (loaded < num_of_samples) {
        // check to see if available write space for right channel in output audio fifo
        // get WSRC (bits 16 to 23) from fifospace reg in audio
        // clear all bits except bits 16 to 23 and then right shift it 16
        int write_space = ((*(audio_ptr + 1)) & 0x00ff0000) >> 16;

        // if there is space to write, load in sample into left and right output fifo
        if (write_space > 0) {
            *(audio_ptr + 2) = value;
            *(audio_ptr + 3) = value;

            loaded++;   // increment loaded counter
        }
    }
}