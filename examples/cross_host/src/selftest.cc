#include <sys/utsname.h>

#include <cstring>
#include <iostream>
#include <map>
#include <string>
#include <vector>

#include "src/greeting.h"

// Built for linux aarch64 on an x86_64 host; run on an arm64 host. Exercises the C++ runtime
// (strings, containers, exceptions) and checks it runs on the machine it was built for.
#ifndef __aarch64__
#error "selftest is built for aarch64 only"
#endif

// Each linux_aarch64_* target defines which toolchain built it; check the compiler agrees.
#if defined(CROSS_TOOLCHAIN_ZIG)
#if !defined(__clang__) || __clang_major__ >= 24
#error "linux_aarch64_zig was not built by zig's clang"
#endif
static const char* kToolchain = "zig";
#elif defined(CROSS_TOOLCHAIN_CLANG)
#if !defined(__clang__) || __clang_major__ < 24
#error "linux_aarch64_clang was not built by Chromium's clang 24"
#endif
static const char* kToolchain = "clang";
#elif defined(CROSS_TOOLCHAIN_GCC)
#if defined(__clang__) || __GNUC__ != 14
#error "linux_aarch64_gcc was not built by gcc 14"
#endif
static const char* kToolchain = "gcc";
#else
#error "no CROSS_TOOLCHAIN_* define: not built by a linux_aarch64_* target"
#endif

int main() {
  struct utsname host;
  if (uname(&host) != 0 || std::strcmp(host.machine, "aarch64") != 0) {
    std::cerr << "not running on aarch64: " << host.machine << std::endl;
    return 2;
  }
  std::map<std::string, std::vector<int>> squares;
  for (int i = 1; i <= 4; ++i) squares["n"].push_back(i * i);
  int sum = 0;
  for (int v : squares["n"]) sum += v;
  bool caught = false;
  try {
    throw std::runtime_error("expected");
  } catch (const std::runtime_error&) {
    caught = true;
  }
  if (sum != 30 || !caught || greeting("arm64") != "Hello, arm64!") {
    std::cerr << "C++ runtime check failed" << std::endl;
    return 1;
  }
  std::cout << "cross-host selftest ok: " << kToolchain << " on " << host.machine << std::endl;
  return 0;
}
