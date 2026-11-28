#include <cstdlib>
#include <cstring>
#include <iostream>

// EXPECT is 1 when the run passes --copt/--cxxopt/--conlyopt (see run_examples.modes).
int main() {
  const bool expect = std::strcmp(std::getenv("EXPECT"), "1") == 0;
#if defined(CMDLINE_COPT) && defined(CMDLINE_CXXOPT) && !defined(CMDLINE_CONLYOPT)
  const bool seen = true;
#elif !defined(CMDLINE_COPT) && !defined(CMDLINE_CXXOPT) && !defined(CMDLINE_CONLYOPT)
  const bool seen = false;
#else
  std::cerr << "--copt/--cxxopt/--conlyopt reached a C++ compile in the wrong combination" << std::endl;
  return 2;
#endif
  if (seen != expect) {
    std::cerr << "command-line C++ flags seen=" << seen << " expected=" << expect << std::endl;
    return 1;
  }
  return 0;
}
