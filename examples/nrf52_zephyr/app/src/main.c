// Zephyr's samples/hello_world.
#include <stdio.h>

int main(void) {
  printf("Hello World! %s\n", CONFIG_BOARD_TARGET);
  return 0;
}
