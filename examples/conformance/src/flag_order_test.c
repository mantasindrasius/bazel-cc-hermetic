/* Order: toolchain defaults, then target flags, then rule flags (the last one wins).
 * The rule's -UNDEBUG beats the opt mode's -DNDEBUG; the rule's CONF_ORDER=2 beats the target's 1. */
#ifdef NDEBUG
#error "rule copts come before the toolchain's compilation-mode flags"
#endif
#if CONF_ORDER != 2
#error "rule copts come before target copts"
#endif
int main(void) { return 0; }
