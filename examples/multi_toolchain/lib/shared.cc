#include "lib/shared.h"

#include <cstdio>

namespace shared {

std::uint32_t fnv1a(const std::string& text) {
  std::uint32_t hash = 0x811c9dc5u;
  for (unsigned char byte : text) {
    hash ^= byte;
    hash *= 0x01000193u;
  }
  return hash;
}

std::string report(const std::string& who) {
  char hex[9];
  // snprintf, not std::snprintf: the xtensa gcc 5.2.0 the Arduino core pairs with does not
  // lift the C99 names into std (its libstdc++ over newlib leaves _GLIBCXX_USE_C99_STDIO
  // unset), and the plain C name is the portable one across every toolchain here.
  snprintf(hex, sizeof hex, "%08x", static_cast<unsigned>(fnv1a("bazel_cc_hermetic")));
  return who + ": fnv1a(bazel_cc_hermetic)=" + hex;
}

}  // namespace shared
