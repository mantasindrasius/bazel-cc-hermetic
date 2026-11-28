#include "conf/api.h" /* strip_include_prefix = "include" */

/* A dependent sees the library's defines, not its copts or local_defines. */
#if LIB_PUBLIC != 1
#error "cc_library defines do not reach dependents"
#endif
#ifdef LIB_PRIVATE
#error "cc_library copts leaked into a dependent"
#endif
#ifdef LIB_LOCAL
#error "cc_library local_defines leaked into a dependent"
#endif

int main(void) { return conf_lib_value() == 42 ? 0 : 1; }
