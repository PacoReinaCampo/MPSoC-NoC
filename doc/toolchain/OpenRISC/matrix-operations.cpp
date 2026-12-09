#include <or1k-wdx.h>

extern "C" void console_write(const char *text);

struct Matrix {
    int cells[2][2];
};

constexpr unsigned int pack_halves(int low, int high)
{
    return (static_cast<unsigned int>(low) & 0xffffu)
        | (static_cast<unsigned int>(high) << 16);
}

constexpr int sign_extend_half(unsigned int value)
{
    return static_cast<int>(value & 0x7fffu) - static_cast<int>(value & 0x8000u);
}

extern "C" int main()
{
    static const volatile Matrix left{{{2, -3}, {4, 1}}};
    static const volatile Matrix right{{{5, 2}, {-2, 3}}};
    constexpr Matrix expected{{{16, -5}, {18, 11}}};

    for (unsigned int row = 0; row < 2; ++row) {
        const auto packed_row = pack_halves(left.cells[row][0], left.cells[row][1]);
        for (unsigned int column = 0; column < 2; ++column) {
            const auto packed_column = pack_halves(right.cells[0][column], right.cells[1][column]);
            const auto products = __or1k_lw_madds_h(0, packed_row, packed_column);
            const auto result = sign_extend_half(products) + sign_extend_half(products >> 16);
            if (result != expected.cells[row][column]) {
                console_write("FAIL ORWDX32 matrix multiplication\n");
                return 1;
            }
        }
    }

    console_write("PASS matrix multiplication (ORWDX32)\n");
    return 0;
}
