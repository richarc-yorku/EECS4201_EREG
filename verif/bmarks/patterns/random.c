#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)

int main(void) {
    uint32_t lfsr = 0xACE1u;
    for (int i = 0; i < 256; i++) {
        uint32_t bit = ((lfsr >> 0) ^ (lfsr >> 2) ^ (lfsr >> 3) ^ (lfsr >> 5)) & 1u;
        lfsr = (lfsr >> 1) | (bit << 15);
        if (lfsr & 1u) DATA[i]++;
        else DATA[i]--;
    }
    return 1;
}
