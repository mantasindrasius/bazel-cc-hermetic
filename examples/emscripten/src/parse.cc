#include "src/parse.h"

#include <cstdlib>
#include <stdexcept>

int parse(const std::string& text) {
  char* end = nullptr;
  const long value = std::strtol(text.c_str(), &end, 10);
  if (text.empty() || *end != '\0') throw std::invalid_argument("not a number: " + text);
  return static_cast<int>(value);
}
