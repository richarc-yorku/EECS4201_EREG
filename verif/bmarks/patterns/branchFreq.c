#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)

int main(void) {
    for (int i = 0; i < 256; i++){
        if (i & 1) 
            DATA[i]++;
        
        if (i & 24)
            DATA[i]--;

        if (i == 27 || i == 54 || i == 81 || i == 108 || i == 135 || i == 162
            || i == 189 || i == 216 || i == 243)
            DATA[i] = DATA[i] + 2;
    }        
    return 1;
}