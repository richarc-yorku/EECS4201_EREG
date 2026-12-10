#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)
#define DATA_SIZE 2048
#define TARGET 0xDEADBEEFu

int main(void) {
    int low = 0;
    int high = DATA_SIZE - 1;

    while (low <= high){
        int mid = (low + high) >> 1;
		uint32_t val = DATA[mid];

        if (val == TARGET)
            return val;
        
        if (val < TARGET)
            low = mid + 1;
        else
            high = mid - 1;
    }
    

    return 0;
}