extern "C" int console_write(const char *text);

extern "C" int main()
{
    static const volatile int left[] = {3, -2, 7, 5};
    static const volatile int right[] = {-1, 4, 2, 3};
    constexpr int expected[] = {2, 2, 9, 8};
    int dot = 0;

    for (unsigned int i = 0; i < 4; ++i) {
        const int a = left[i];
        const int b = right[i];
        if (a + b != expected[i]) {
            console_write("FAIL vector sum\n");
            return 1;
        }
        dot += a * b;
    }
    if (dot != 18) {
        console_write("FAIL vector dot product\n");
        return 1;
    }

    constexpr unsigned char bytes_left[] = {1, 2, 3, 4};
    constexpr unsigned char bytes_right[] = {5, 6, 7, 8};
    constexpr unsigned char bytes_expected[] = {6, 8, 10, 12};
    unsigned char bytes_sum[4];
    unsigned long vl;

    __asm__ volatile (
        "vsetivli %[vl], 4, e8, m1, ta, ma\n\t"
        "vle8.v v8, (%[left])\n\t"
        "vle8.v v9, (%[right])\n\t"
        "vadd.vv v8, v8, v9\n\t"
        "vse8.v v8, (%[sum])"
        : [vl] "=&r"(vl)
        : [left] "r"(bytes_left), [right] "r"(bytes_right), [sum] "r"(bytes_sum)
        : "v8", "v9", "memory");

    if (vl != 4) {
        console_write("FAIL RVV byte vector length\n");
        return 1;
    }
    for (unsigned int i = 0; i < 4; ++i) {
        if (bytes_sum[i] != bytes_expected[i]) {
            console_write("FAIL RVV byte sum\n");
            return 1;
        }
    }

    return console_write("PASS vector operations (RV64GC and RVV)\n");
}
