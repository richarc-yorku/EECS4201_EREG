#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)

int main(void) {
    int a = 0, b = 1;

    for (int i = 0; i < 128; i++) {
        int temp = a+b;
        a = b;
        b = temp;
    }
    return 1;
}
