#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)

int main(void) {
    for (int i = 0; i < 512; i++){
        if (funct1(i))
            DATA[i]++;

        if (funct2(i))
            DATA[i]--;
        
        DATA[i] = DATA[i] + funct3();
    }
    return 1;
}

int funct1(int a) {
    return !(a & 8);
}

int funct2(int a) {
    return (a == 1);
}

int funct3() {
    return DATA[1];
}