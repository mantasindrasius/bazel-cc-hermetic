#include <features.h>

// The toolchain's Ubuntu bionic sysroot has glibc 2.27; any CI host has a newer one, so this only
// compiles when the sysroot inside the compiler archive is used instead of the host's headers.
static_assert(__GLIBC__ == 2 && __GLIBC_MINOR__ == 27, "glibc headers are not the toolchain sysroot's");

int main() { return 0; }
