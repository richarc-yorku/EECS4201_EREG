#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)
#define TARGET 0x12345678

int main(void) {
    for (int i = 0; i < 512; i++)
        if (DATA[i] == TARGET)
			return 1;
    return 0;
}