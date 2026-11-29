// The toolchain redacts the date macros, so a binary built today and one built next week are
// byte-identical. Passes only when __DATE__, __TIME__ and __TIMESTAMP__ expand to "redacted".
#include <cstdio>
#include <cstring>

int main() {
  const char* date = __DATE__;
  const char* time = __TIME__;
  const char* stamp = __TIMESTAMP__;
  std::printf("__DATE__=%s __TIME__=%s __TIMESTAMP__=%s\n", date, time, stamp);
  if (std::strcmp(date, "redacted") != 0 || std::strcmp(time, "redacted") != 0 ||
      std::strcmp(stamp, "redacted") != 0) {
    std::printf("FAIL: the zig family does not redact the date macros\n");
    return 1;
  }
  return 0;
}
