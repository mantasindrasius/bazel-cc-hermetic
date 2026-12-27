#include <windows.h>

#include <iostream>
#include <map>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>

#include "src/greeting.h"
#include "src/compiler.h"

// Built on another system, run on Windows. Exercises the C++ runtime (strings, containers, exceptions,
// threads) and checks it runs on the machine it was built for.
#if !defined(_MSC_VER) || defined(__MINGW32__)
#error "selftest is built for the MSVC ABI only"
#endif
#if defined(_M_X64)
static const char* kCpu = "x86_64";
static const WORD kNative = PROCESSOR_ARCHITECTURE_AMD64;
#elif defined(_M_ARM64)
static const char* kCpu = "aarch64";
static const WORD kNative = PROCESSOR_ARCHITECTURE_ARM64;
#else
#error "selftest is built for x86_64 and aarch64 only"
#endif

int main() {
  // Windows on arm64 also runs x86_64 programs, so ask for the machine's own architecture.
  SYSTEM_INFO info;
  GetNativeSystemInfo(&info);
  if (info.wProcessorArchitecture != kNative) {
    std::cerr << "built for " << kCpu << ", but the processor architecture is " << info.wProcessorArchitecture << std::endl;
    return 2;
  }
  std::map<std::string, std::vector<int>> squares;
  std::thread fill([&] { for (int i = 1; i <= 4; ++i) squares["n"].push_back(i * i); });
  fill.join();
  int sum = 0;
  for (int v : squares["n"]) sum += v;
  bool caught = false;
  try {
    throw std::runtime_error("expected");
  } catch (const std::runtime_error&) {
    caught = true;
  }
  if (sum != 30 || !caught || greeting("Windows") != "Hello, Windows!") {
    std::cerr << "C++ runtime check failed" << std::endl;
    return 1;
  }
  std::cout << "cl selftest ok: " << kCpu << std::endl;
  return 0;
}
