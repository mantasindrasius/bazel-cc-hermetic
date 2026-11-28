// Per-target flags of the linux_x86_64 target reach a C++ compile; other targets' flags do not.
static_assert(CONF_TARGET_COPT == 1, "target copts reach C++");
static_assert(CONF_TARGET_CXXOPT == 1, "target cxxopts reach C++");
static_assert(__cplusplus == 202002L, "target cxxopts -std=c++20 applies");
#if !__has_include(<_cygwin.h>)
#error "target include_dirs is not on the include path"
#endif
#ifdef CONF_AARCH64
#error "the linux_aarch64 target's copts leaked into linux_x86_64"
#endif
#ifdef CONF_WASM
#error "the wasm32 target's copts leaked into linux_x86_64"
#endif
int main() { return 0; }
