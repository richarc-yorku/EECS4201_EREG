#define ITERATIONS  100
#define OUTER_LOOPS 20
#define INNER_LOOPS 15

int result = 0;

int main(void) {
    int sum = 0;

    // 1. Repeated execution of the same branch addresses.
    for (int i = 0; i < ITERATIONS; i++) {
        if (i & 1)
            sum += 3;
        else
            sum += 7;
    }

    // 2. Multiple branches with different target addresses.
    for (int i = 0; i < ITERATIONS; i++) {
        if (i % 4 == 0)
            sum += 11;
        else if (i % 4 == 1)
            sum += 13;
        else if (i % 4 == 2)
            sum += 17;
        else
            sum += 19;
    }

    // 3. Nested loops.
    for (int i = 0; i < OUTER_LOOPS; i++) {
        for (int j = 0; j < INNER_LOOPS; j++) {
            sum += i + j;
        }
    }

    // 4. Nested conditional branches.
    for (int i = 0; i < ITERATIONS; i++) {
        if (i < 25) {
            sum += 23;
        } else if (i < 50) {
            if (i & 1)
                sum += 29;
            else
                sum += 31;
        } else if (i < 75) {
            sum += 37;
        } else {
            sum += 41;
        }
    }

    // 5. Alternating branch outcomes.
    for (int i = 0; i < ITERATIONS; i++) {
        if ((i & 3) == 0)
            sum += 43;
    }

    // Prevent the compiler from eliminating the benchmark.
    result = sum;

    return result;
}
