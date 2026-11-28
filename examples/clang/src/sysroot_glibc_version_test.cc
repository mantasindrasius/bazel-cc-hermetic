#include <features.h>

// The Debian bullseye sysroot from Chromium reports glibc 2.26 in <features.h> (Chromium patches
// it down from 2.31 for compatibility). Any CI host has a newer glibc, so this only compiles when
// the sysroot's headers are used instead of the host's.
static_assert(__GLIBC__ == 2 && __GLIBC_MINOR__ == 26, "glibc headers are not the Debian sysroot's");

int main() { return 0; }
