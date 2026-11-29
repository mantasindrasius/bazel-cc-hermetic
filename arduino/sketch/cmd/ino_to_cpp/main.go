// ino_to_cpp writes the C++ source of an Arduino sketch: ino_to_cpp --main <path> --out <file.cpp> <ino>...
package main

import (
	"flag"
	"fmt"
	"os"

	"github.com/mantasindrasius/bazel-cc-hermetic/arduino/sketch"
)

func main() {
	mainFile := flag.String("main", "", "the sketch's main .ino file")
	out := flag.String("out", "", "the C++ file to write")
	flag.Parse()
	// TODO(pr-3): implement — read the inputs, call sketch.Merge, write --out.
	_, err := sketch.Merge(nil, *mainFile)
	fmt.Fprintf(os.Stderr, "ino_to_cpp: %v (out %s)\n", err, *out)
	os.Exit(1)
}
