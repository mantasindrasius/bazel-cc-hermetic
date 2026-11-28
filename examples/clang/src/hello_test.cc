#include <iostream>
#include <string>

#include "src/greeting.h"

int main() {
  const std::string actual = greeting("clang");
  std::cout << actual << std::endl;
  return actual == "Hello, clang!" ? 0 : 1;
}
