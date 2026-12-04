#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)
#define DATA_SIZE 512
#define TARGET 0x12345678

int main(void) {
    int low = 0;
    int high = DATA_SIZE - 1;

    while (low <= high){
        int mid = (low + high) >> 2;

        if (DATA[mid] = TARGET)
            return DATA[mid];
        
        if (DATA[mid] < TARGET)
            low = mid + 1;
        else
            high = mid - 1;
    }
    

    return 0;
}