#include <iostream>
#include <string>

#include "src/greeting.h"

int main() {
  const std::string actual = greeting("zig");
  std::cout << actual << std::endl;
  if (actual != "Hello, zig!") {
    std::cerr << "unexpected greeting: " << actual << std::endl;
    return 1;
  }
  return 0;
}
