extern "C" int hello_write(const char *text, unsigned long length);

extern "C" int main()
{
    static constexpr char message[] = "Hello, ToolChain!\n";
    return hello_write(message, sizeof(message) - 1);
}
