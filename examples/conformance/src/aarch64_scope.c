/* Built for linux_aarch64 only: its own copts arrive, the x86_64 target's flags do not. */
#if CONF_AARCH64 != 1
#error "the linux_aarch64 target's copts did not arrive"
#endif
#ifdef CONF_TARGET_COPT
#error "the linux_x86_64 target's copts leaked into linux_aarch64"
#endif
#if __has_include(<_cygwin.h>)
#error "the linux_x86_64 target's include_dirs leaked into linux_aarch64"
#endif
int main(void) { return 0; }
