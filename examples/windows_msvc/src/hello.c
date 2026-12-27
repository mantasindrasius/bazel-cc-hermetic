#include <stdio.h>

#ifndef _WIN32
#error "hello is built for Windows only"
#endif

int main(void) {
  puts("Hello, Windows!");
  return 0;
}
