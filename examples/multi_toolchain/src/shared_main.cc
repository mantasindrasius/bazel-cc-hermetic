#include <iostream>

#include "lib/shared.h"

// Prints the shared library's report; the same line is expected from every target.
int main() {
  std::cout << shared::report("shared") << std::endl;
  return 0;
}
