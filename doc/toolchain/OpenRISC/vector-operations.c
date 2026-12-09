extern void console_write(const char *text);
extern int orvdx_add(unsigned int left, unsigned int right, unsigned int *result);

int main(void)
{
    static const volatile int left[] = {3, -2, 7, 5};
    static const volatile int right[] = {-1, 4, 2, 3};
    static const int expected[] = {2, 2, 9, 8};
    int dot = 0;

    for (unsigned int i = 0; i < 4; ++i) {
        int a = left[i];
        int b = right[i];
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

    /* Probe four byte lanes. An illegal instruction leaves result untouched. */
    unsigned int result = 0xdeadbeefu;
    if (orvdx_add(0x04030201u, 0x08070605u, &result)) {
        if (result != 0x0c0a0806u) {
            console_write("FAIL ORVDX32 byte sum\n");
            return 1;
        }
        console_write("PASS vector operations (ORBIS32 and ORVDX32)\n");
    } else {
        if (result != 0xdeadbeefu) {
            console_write("FAIL ORVDX32 trap modified result\n");
            return 1;
        }
        console_write("PASS vector operations (ORBIS32, ORVDX32 illegal instruction)\n");
    }
    return 0;
}
