
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <inttypes.h>

#define DATA_BASE 0x01010000u
#define NULL_ADDR UINT32_MAX

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "usage: %s <filename>\n", argv[0]);
        return 1;
    }

    FILE *in = fopen(argv[1], "r");
    if (!in) {
        perror(argv[1]);
        return 1;
    }

    size_t cap = 1024, n = 0;
    uint32_t *arr = malloc(cap * sizeof *arr);
    if (!arr) { perror("malloc"); fclose(in); return 1; }

    uint32_t value;
    while (fscanf(in, "%" SCNx32, &value) == 1) {
        if (n == cap) {
            cap *= 2;
            uint32_t *tmp = realloc(arr, cap * sizeof *arr);
            if (!tmp) { perror("realloc"); free(arr); fclose(in); return 1; }
            arr = tmp;
        }
        arr[n++] = value;
    }
    fclose(in);

    if (n > (UINT32_MAX - DATA_BASE) / 12) {
        fprintf(stderr, "Too many nodes for address space\n");
        free(arr);
        return 1;
    }

    char outname[64];
    snprintf(outname, sizeof outname, "%zu_t.x", n);

    FILE *out = fopen(outname, "w");
    if (!out) {
        perror(outname);
        free(arr);
        return 1;
    }

    for (size_t i = 0; i < n; i++) {
        uint32_t left = (2 * i + 1 < n)
            ? DATA_BASE + (2 * i + 1) * 12
            : NULL_ADDR;

        uint32_t right = (2 * i + 2 < n)
            ? DATA_BASE + (2 * i + 2) * 12
            : NULL_ADDR;

        fprintf(out, "%08" PRIx32 "\n", arr[i]);
        fprintf(out, "%08" PRIx32 "\n", left);
        fprintf(out, "%08" PRIx32 "\n", right);
    }

    fclose(out);
    free(arr);

    return 0;
}
