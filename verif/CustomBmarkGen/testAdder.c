#include <stdint.h>

#define DATA_BASE 0x02000000u
#define DATA ((volatile uint32_t *)DATA_BASE)

int main(void) {
    for (int i = 0; i < 16; i++)
        DATA[i] = DATA[i] + 1;   // your work here
    return 0;
}