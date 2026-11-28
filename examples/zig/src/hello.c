#include <stdio.h>
#include <string.h>

int main(void) {
  char buffer[32];
  snprintf(buffer, sizeof buffer, "Hello, %s!", "C");
  puts(buffer);
  return strcmp(buffer, "Hello, C!") == 0 ? 0 : 1;
}
