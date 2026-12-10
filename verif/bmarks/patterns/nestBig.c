#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)

int main(void) {
    for (int i = 0; i < 32; i++)
        for (int j = 0; j < 16; j++)
            DATA[i]++;
    return 1;
}