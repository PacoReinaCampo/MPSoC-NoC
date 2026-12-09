#include <or1k-ydx.h>

extern void console_write(const char *text);

static unsigned int pack_plane(const volatile int plane[2][2])
{
    return ((unsigned int)plane[0][0] & 0xffu)
        | (((unsigned int)plane[0][1] & 0xffu) << 8)
        | (((unsigned int)plane[1][0] & 0xffu) << 16)
        | (((unsigned int)plane[1][1] & 0xffu) << 24);
}

int main(void)
{
    static const volatile int input[2][2][2] = {
        {{120, -120}, {3, 12}},
        {{-10, 110}, {25, -5}}
    };
    static const volatile int bias[2][2] = {{20, -20}, {20, -20}};
    static const int expected[2][2][2] = {
        {{127, -128}, {23, -8}},
        {{10, 90}, {45, -25}}
    };
    static const int expected_max[2][2] = {{127, 90}, {45, -8}};
    unsigned int packed_bias = pack_plane(bias);

    /* Broadcast the bias across both planes, then reduce across that axis. */
    unsigned int first = __or1k_ly_adds_b(pack_plane(input[0]), packed_bias);
    unsigned int second = __or1k_ly_adds_b(pack_plane(input[1]), packed_bias);
    if (first != pack_plane(expected[0]) || second != pack_plane(expected[1])) {
        console_write("FAIL ORYDX32 tensor broadcast with saturation\n");
        return 1;
    }
    if (__or1k_ly_max_b(first, second) != pack_plane(expected_max)) {
        console_write("FAIL ORYDX32 tensor max reduction\n");
        return 1;
    }

    console_write("PASS tensor broadcast and max reduction (ORYDX32)\n");
    return 0;
}
