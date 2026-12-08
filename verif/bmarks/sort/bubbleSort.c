#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)
#define DATA_SIZE 256

int main(void) {
    for (int i = 0; i < DATA_SIZE - 1; i++) {
        for (int j = 0; j < DATA_SIZE - i - 1; j++) {
            if (DATA[j] > DATA[j+1]) {
                int temp = DATA[j];
                DATA[j] = DATA[j+1];
                DATA[j+1] = temp;
            }
        }
    }
	
	for (int i = 0; i < DATA_SIZE - 1; i++) {
		if (DATA[i] > DATA[i+1]) {
			return 0;
		}
	}
    return 1;
}