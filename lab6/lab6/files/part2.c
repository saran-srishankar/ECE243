#define AUDIO_BASE 0xff203040

int main() {
    // volatile since values at audio_ptr will change due to hardware
    // (instead of its values changing within this code, so compiler should not optimize)
    volatile int *audio_ptr = (int *)AUDIO_BASE;

    // will be used to check if audio has any samples available to read
    int fifospace;

    // values to copy into output fifo
    int left, right;

    while (1) {
        // get fifospace data at address AUDIO_BASE + 4
        fifospace = *(audio_ptr + 1);

        // clear all but bits 0 - 7 (this corresponds to RARC)
        // this tells us how many samples are available to read from right channel
        fifospace = fifospace & 0x000000ff;

        // if samples are available to be read
        if (fifospace > 0) {
            // dequeue left and right channel sample from input fifo
            left = *(audio_ptr + 2);
            right = *(audio_ptr + 3);

            // queue left and right channel in output fifo
            *(audio_ptr + 2) = left;
            *(audio_ptr + 3) = right;
        }
    }

    return 0;
}