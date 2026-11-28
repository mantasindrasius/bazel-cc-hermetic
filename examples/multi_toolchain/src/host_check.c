#if !defined(__x86_64__) || !defined(__clang__)
#error "host_named_test must be built for x86_64 by the linux_x86_64 target's zig"
#endif
int main(void) { return 0; }
