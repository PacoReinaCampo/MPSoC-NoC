int hello_write(const char *text, unsigned long length);

int main(void)
{
    static const char message[] = "Hello, ToolChain!\n";
    return hello_write(message, sizeof(message) - 1);
}
