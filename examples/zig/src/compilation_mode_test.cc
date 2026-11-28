#include <cstdio>
#include <cstdlib>
#include <cstring>

// MODE is $(COMPILATION_MODE); NDEBUG must be defined exactly in opt mode.
int main() {
  const char* mode = std::getenv("MODE");
  if (mode == nullptr) {
    std::puts("MODE is not set");
    return 2;
  }
#ifdef NDEBUG
  const bool ndebug = true;
#else
  const bool ndebug = false;
#endif
  const bool opt = std::strcmp(mode, "opt") == 0;
  if (ndebug != opt) {
    std::printf("MODE=%s but NDEBUG is %s\n", mode, ndebug ? "defined" : "not defined");
    return 1;
  }
  return 0;
}
