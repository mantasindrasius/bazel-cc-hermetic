/* The string literal records which compiler built this binary: Chromium's clang 24 or zig's clang.
   main reads it through a volatile pointer: at -O2 (the `-c opt` mode) a plain `kBuiltBy[0] == 0`
   folds to a constant and the literal is dropped from the binary's bytes, which is what the
   tests grep for. */
#if defined(__clang_major__) && __clang_major__ >= 24
static const char kBuiltBy[] = "built-by-chromium-clang";
#elif defined(__clang__)
static const char kBuiltBy[] = "built-by-zig-clang";
#else
static const char kBuiltBy[] = "built-by-unknown";
#endif

int main(void) {
    volatile const char *built_by = kBuiltBy;
    return built_by[0] == 0;
}
