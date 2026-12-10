#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "usage: %s <count>\n", argv[0]);
        return 1;
    }

    int count = atoi(argv[1]);
    if (count <= 0) {
        fprintf(stderr, "count must be a positive integer\n");
        return 1;
    }

    char filename[64];
    snprintf(filename, sizeof filename, "%d.x", count);

    FILE *f = fopen(filename, "w");
    if (!f) {
        perror(filename);
        return 1;
    }

    srand((unsigned)time(NULL));

    for (int i = 0; i < count; i++) {
        uint32_t x;
        x  = (uint32_t)(rand() & 0xff);
        x |= (uint32_t)(rand() & 0xff) << 8;
        x |= (uint32_t)(rand() & 0xff) << 16;
        x |= (uint32_t)(rand() & 0xff) << 24;
        fprintf(f, "%08x\n", x);
    }

    fclose(f);
    return 0;
}