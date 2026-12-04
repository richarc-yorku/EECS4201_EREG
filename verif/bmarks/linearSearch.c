#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)
#define DATA_SIZE 512
#define TARGET 0x12345678

int main(void) {
    for (int i = 0; i < DATA_SIZE; i++)
        if (DATA[i] == TARGET)
			return DATA[i];
    return 0;
}