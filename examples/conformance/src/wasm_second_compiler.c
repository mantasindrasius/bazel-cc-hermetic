/* Built for wasm32 by the second compiler (Chromium clang 24), with its target's copts only. */
#if CONF_WASM != 1
#error "the wasm32 target's copts did not arrive"
#endif
#if !defined(__clang_major__) || __clang_major__ < 24
#error "wasm32 was not built by the Chromium clang compiler"
#endif
#ifdef CONF_TARGET_COPT
#error "the linux_x86_64 target's copts leaked into wasm32"
#endif
__attribute__((export_name("add"))) int add(int a, int b) { return a + b; }
