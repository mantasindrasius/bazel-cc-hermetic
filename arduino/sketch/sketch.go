// Package sketch turns the .ino files of an Arduino sketch into one C++ source, the way the
// Arduino builder preprocesses a sketch: the main file first, the other files sorted by base
// name, `#include <Arduino.h>` in front, prototypes for the functions the sketch defines, and
// `#line` directives that point compiler messages back at the .ino files.
package sketch

import "errors"

// File is one .ino file of a sketch. Name is the path the `#line` directives carry.
type File struct {
	Name    string
	Content string
}

// Merge returns the C++ source of the sketch whose files are files and whose main file is the
// one named main.
func Merge(files []File, main string) ([]byte, error) {
	// TODO(pr-3): implement
	return nil, errors.New("sketch.Merge: not implemented")
}
