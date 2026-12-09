extern "C" int console_write(const char *text);

extern "C" int main()
{
    constexpr int left[2][2] = {{2, -3}, {4, 1}};
    constexpr int right[2][2] = {{5, 2}, {-2, 3}};
    constexpr int expected[2][2] = {{16, -5}, {18, 11}};

    for (unsigned int row = 0; row < 2; ++row) {
        int result[2];
        unsigned long wl;

        /* Compute both columns of this row in parallel. */
        __asm__ volatile (
            "wsetwli %[wl], %[columns], e32, m1, ta, ma\n\t"
            "wle32.w w8, (%[first_row])\n\t"
            "wle32.w w9, (%[second_row])\n\t"
            "wmul.wx w8, w8, %[first_factor]\n\t"
            "wmacc.wx w8, %[second_factor], w9\n\t"
            "wse32.w w8, (%[result])"
            : [wl] "=&r"(wl)
            : [columns] "r"(2), [first_row] "r"(right[0]), [second_row] "r"(right[1]),
              [first_factor] "r"(left[row][0]), [second_factor] "r"(left[row][1]),
              [result] "r"(result)
            : "memory");

        if (wl != 2) {
            console_write("FAIL Xw matrix row length\n");
            return 1;
        }
        for (unsigned int column = 0; column < 2; ++column) {
            if (result[column] != expected[row][column]) {
                console_write("FAIL Xw matrix multiplication\n");
                return 1;
            }
        }
    }

    return console_write("PASS matrix multiplication (Xw)\n");
}
