#pragma once

#include <string>

// Throws std::invalid_argument when `text` is not a number.
int parse(const std::string& text);
