/* The string literal records which compiler built this binary: Chromium's clang 24 or zig's clang. */
#if defined(__clang_major__) && __clang_major__ >= 24
static const char kBuiltBy[] = "built-by-chromium-clang";
#elif defined(__clang__)
static const char kBuiltBy[] = "built-by-zig-clang";
#else
static const char kBuiltBy[] = "built-by-unknown";
#endif

int main(void) { return kBuiltBy[0] == 0; }
