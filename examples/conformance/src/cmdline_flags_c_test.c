#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(void) {
  const int expect = strcmp(getenv("EXPECT"), "1") == 0;
#if defined(CMDLINE_COPT) && defined(CMDLINE_CONLYOPT) && !defined(CMDLINE_CXXOPT)
  const int seen = 1;
#elif !defined(CMDLINE_COPT) && !defined(CMDLINE_CONLYOPT) && !defined(CMDLINE_CXXOPT)
  const int seen = 0;
#else
  fputs("--copt/--cxxopt/--conlyopt reached a C compile in the wrong combination\n", stderr);
  return 2;
#endif
  if (seen != expect) {
    fprintf(stderr, "command-line C flags seen=%d expected=%d\n", seen, expect);
    return 1;
  }
  return 0;
}
