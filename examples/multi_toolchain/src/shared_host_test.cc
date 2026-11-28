#include <iostream>

#include "lib/shared.h"

int main() {
  if (shared::fnv1a("bazel_cc_hermetic") != 0x90b5cd70u) return 1;
  if (shared::report("shared") != "shared: fnv1a(bazel_cc_hermetic)=90b5cd70") return 2;
  std::cout << shared::report("host") << std::endl;
  return 0;
}
