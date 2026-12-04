#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <inttypes.h>

static int cmp(const void *a, const void *b) {
    uint32_t x = *(const uint32_t *)a;
    uint32_t y = *(const uint32_t *)b;
    return (x > y) - (x < y);
}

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

    qsort(arr, n, sizeof *arr, cmp);

    char outname[64];
    snprintf(outname, sizeof outname, "%zu_s.x", n);

    FILE *out = fopen(outname, "w");
    if (!out) {
        perror(outname);
        free(arr);
        return 1;
    }

    for (size_t i = 0; i < n; i++)
        fprintf(out, "%08" PRIx32 "\n", arr[i]);

    fclose(out);
    free(arr);
    
    return 0;
}