#include <string.h>
const char* arch_name(void);
int main(void) { return strcmp(arch_name(), "conf-arch-default") == 0 ? 0 : 1; }
