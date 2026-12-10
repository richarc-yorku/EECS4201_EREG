#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)

int main(void) {
    for (int i = 0; i < 256; i++)
        if (i & 1) DATA[i]++;
        else DATA[i]--;
    return 1;
}