#include <iostream>
#include <string>

#include "src/greeting.h"

int main() {
  const std::string actual = greeting("gcc");
  std::cout << actual << std::endl;
  return actual == "Hello, gcc!" ? 0 : 1;
}
