/* The string literal records whose toolchain compiled this binary: each cc.target of this example
   passes its module's name as TOOLCHAIN_OWNER in its copts. main reads it through a volatile
   pointer so that `-c opt` keeps the literal in the binary's bytes, which is what the tests grep
   for. */
#define OWNER_STRING2(x) #x
#define OWNER_STRING(x) OWNER_STRING2(x)

#ifndef TOOLCHAIN_OWNER
#define TOOLCHAIN_OWNER unknown
#endif

static const char kOwner[] = "toolchain-owner-" OWNER_STRING(TOOLCHAIN_OWNER);

int main(void) {
    volatile const char *owner = kOwner;
    return owner[0] == 0;
}
