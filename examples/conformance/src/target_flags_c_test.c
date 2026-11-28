/* Target copts and include_dirs reach a C compile; target cxxopts do not. */
#if CONF_TARGET_COPT != 1
#error "target copts do not reach C"
#endif
#ifdef CONF_TARGET_CXXOPT
#error "target cxxopts leaked into a C compile"
#endif
#if !__has_include(<_cygwin.h>)
#error "target include_dirs is not on the C include path"
#endif
int main(void) { return 0; }
