#include <stdio.h>
#include <string.h>

/* A date in the program would make every build differ. */
int main(void) {
  puts(__DATE__ " " __TIME__ " " __TIMESTAMP__);
  return strcmp(__DATE__ __TIME__ __TIMESTAMP__, "redactedredactedredacted") != 0;
}
