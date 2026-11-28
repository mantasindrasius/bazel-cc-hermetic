#include <stdio.h>

/* Built in the exec configuration and run by a genrule: writes the header given as argv[1]. */
int main(int argc, char** argv) {
  if (argc != 2) return 2;
  FILE* out = fopen(argv[1], "w");
  if (out == NULL) return 1;
  fputs("#pragma once\n#define GENERATED_BY_EXEC_TOOL 1\n", out);
  return fclose(out) == 0 ? 0 : 1;
}
