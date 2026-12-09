#include <or1k-wdx.h>

extern void console_write(const char *text);

static unsigned int pack_halves(int low, int high)
{
    return ((unsigned int)low & 0xffffu) | ((unsigned int)high << 16);
}

static int sign_extend_half(unsigned int value)
{
    return (int)(value & 0x7fffu) - (int)(value & 0x8000u);
}

int main(void)
{
    static const volatile int left[2][2] = {{2, -3}, {4, 1}};
    static const volatile int right[2][2] = {{5, 2}, {-2, 3}};
    static const int expected[2][2] = {{16, -5}, {18, 11}};

    for (unsigned int row = 0; row < 2; ++row) {
        unsigned int packed_row = pack_halves(left[row][0], left[row][1]);
        for (unsigned int column = 0; column < 2; ++column) {
            unsigned int packed_column = pack_halves(right[0][column], right[1][column]);
            unsigned int products = __or1k_lw_madds_h(0, packed_row, packed_column);
            int result = sign_extend_half(products) + sign_extend_half(products >> 16);
            if (result != expected[row][column]) {
                console_write("FAIL ORWDX32 matrix multiplication\n");
                return 1;
            }
        }
    }

    console_write("PASS matrix multiplication (ORWDX32)\n");
    return 0;
}
