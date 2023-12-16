#include <stdio.h>
#include <float.h>

char* get_text() {
    char* buffer = new char[50];

    sprintf(buffer, "Hello, World! %f", FLT_MAX);

    return buffer;
}
