extern int console_write(const char *text);

int main(void)
{
    static const signed char input[2][2][2] = {
        {{120, -120}, {3, 12}},
        {{-10, 110}, {25, -5}}
    };
    static const signed char bias[2][2] = {{20, -20}, {20, -20}};
    static const signed char expected[2][2][2] = {
        {{127, -128}, {23, -8}},
        {{10, 90}, {45, -25}}
    };
    static const signed char expected_max[2][2] = {{127, 90}, {45, -8}};
    signed char result[2][2][2];
    signed char maximum[2][2];
    unsigned long yl;

    /* Broadcast the bias across both planes, then reduce across that axis. */
    __asm__ volatile (
        "ysetyli %[yl], %[cells], e8, m1, ta, ma\n\t"
        "yle8.y y8, (%[first])\n\t"
        "yle8.y y9, (%[second])\n\t"
        "yle8.y y10, (%[bias])\n\t"
        "ysadd.yy y8, y8, y10\n\t"
        "ysadd.yy y9, y9, y10\n\t"
        "yse8.y y8, (%[first_result])\n\t"
        "yse8.y y9, (%[second_result])\n\t"
        "ymax.yy y8, y8, y9\n\t"
        "yse8.y y8, (%[maximum])"
        : [yl] "=&r"(yl)
        : [cells] "r"(4), [first] "r"(input[0]), [second] "r"(input[1]),
          [bias] "r"(bias), [first_result] "r"(result[0]),
          [second_result] "r"(result[1]), [maximum] "r"(maximum)
        : "memory");

    if (yl != 4) {
        console_write("FAIL Xy tensor plane length\n");
        return 1;
    }
    for (unsigned int row = 0; row < 2; ++row) {
        for (unsigned int column = 0; column < 2; ++column) {
            if (result[0][row][column] != expected[0][row][column]
                || result[1][row][column] != expected[1][row][column]) {
                console_write("FAIL Xy tensor broadcast with saturation\n");
                return 1;
            }
            if (maximum[row][column] != expected_max[row][column]) {
                console_write("FAIL Xy tensor max reduction\n");
                return 1;
            }
        }
    }

    return console_write("PASS tensor broadcast and max reduction (Xy)\n");
}
