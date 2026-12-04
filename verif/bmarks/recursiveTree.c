#include <stdint.h>

#define DATA_BASE 0x01010000u
#define DATA ((volatile uint32_t *)DATA_BASE)
#define DATA_SIZE 128

int count = DATA_SIZE;

int main(void) {
    return traverse(0);
}

int traverse(int node) {
    if (node == -1 || count <= 0) {
        return 0;
    }

    count--;

    int value = DATA[node * 3];
    int left = DATA[node * 3 + 1];
    int right = DATA[node * 3 + 2];

    int sum = traverse(left);
    sum += value;
    sum += traverse(right);

    return sum;
}