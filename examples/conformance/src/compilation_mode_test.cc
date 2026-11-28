#include <cstdio>
#include <cstdlib>
#include <cstring>

// NDEBUG is defined exactly in opt mode (fastbuild, dbg and opt are all run).
int main() {
  const char* mode = std::getenv("MODE");
#ifdef NDEBUG
  const bool ndebug = true;
#else
  const bool ndebug = false;
#endif
  if (ndebug != (std::strcmp(mode, "opt") == 0)) {
    std::printf("MODE=%s but NDEBUG is %s\n", mode, ndebug ? "defined" : "not defined");
    return 1;
  }
  return 0;
}
