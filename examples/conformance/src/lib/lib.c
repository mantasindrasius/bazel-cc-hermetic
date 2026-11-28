#include "conf/api.h"

/* The library's own compile sees its private copts, local_defines and public defines. */
#if LIB_PRIVATE != 1 || LIB_LOCAL != 1 || LIB_PUBLIC != 1
#error "a cc_library does not see its own copts / local_defines / defines"
#endif

int conf_lib_value(void) { return 42; }
