#include <cstdio>
#include <stdexcept>

#include "src/parse.h"

int main() {
  std::printf("%d, then ", parse("42"));
  try {
    parse("x");
  } catch (const std::invalid_argument& e) {
    std::printf("caught: %s\n", e.what());
    return 0;
  }
  return 1;
}
