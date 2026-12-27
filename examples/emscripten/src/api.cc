#include <stdexcept>

#include "src/parse.h"

// Implemented in JavaScript (src/host.js).
extern "C" void report_error(const char* message);

extern "C" int parse_or(const char* text, int fallback) {
  try {
    return parse(text);
  } catch (const std::invalid_argument& e) {
    report_error(e.what());
    return fallback;
  }
}
