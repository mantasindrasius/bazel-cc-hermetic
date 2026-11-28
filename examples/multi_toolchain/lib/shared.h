#pragma once

#include <cstdint>
#include <string>

namespace shared {

// 32-bit FNV-1a: the same bytes give the same value on every target.
std::uint32_t fnv1a(const std::string& text);

// "<who>: fnv1a(bazel_cc_hermetic)=90b5cd70" — the line every binary prints.
std::string report(const std::string& who);

}  // namespace shared
