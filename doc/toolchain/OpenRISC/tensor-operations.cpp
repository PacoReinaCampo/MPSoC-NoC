#include <or1k-ydx.h>

extern "C" void console_write(const char *text);

struct Plane {
    int cells[2][2];

    unsigned int packed() const volatile
    {
        return (static_cast<unsigned int>(cells[0][0]) & 0xffu)
            | ((static_cast<unsigned int>(cells[0][1]) & 0xffu) << 8)
            | ((static_cast<unsigned int>(cells[1][0]) & 0xffu) << 16)
            | ((static_cast<unsigned int>(cells[1][1]) & 0xffu) << 24);
    }
};

extern "C" int main()
{
    static const volatile Plane input[2] = {
        {{{120, -120}, {3, 12}}},
        {{{-10, 110}, {25, -5}}}
    };
    static const volatile Plane bias{{{20, -20}, {20, -20}}};
    constexpr Plane expected[2] = {
        {{{127, -128}, {23, -8}}},
        {{{10, 90}, {45, -25}}}
    };
    constexpr Plane expected_max{{{127, 90}, {45, -8}}};
    const auto packed_bias = bias.packed();

    const auto first = __or1k_ly_adds_b(input[0].packed(), packed_bias);
    const auto second = __or1k_ly_adds_b(input[1].packed(), packed_bias);
    if (first != expected[0].packed() || second != expected[1].packed()) {
        console_write("FAIL ORYDX32 tensor broadcast with saturation\n");
        return 1;
    }
    if (__or1k_ly_max_b(first, second) != expected_max.packed()) {
        console_write("FAIL ORYDX32 tensor max reduction\n");
        return 1;
    }

    console_write("PASS tensor broadcast and max reduction (ORYDX32)\n");
    return 0;
}
