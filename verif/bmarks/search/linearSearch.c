#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)
#define DATA_SIZE 2048
#define TARGET 0xDEADBEEFu

int main(void) {
    for (int i = 0; i < DATA_SIZE; i++)
        if (DATA[i] == TARGET)
			return DATA[i];
    return 0;
}