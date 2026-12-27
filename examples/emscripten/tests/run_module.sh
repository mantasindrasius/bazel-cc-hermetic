#!/bin/sh
# Usage: run_module.sh <node> <test.cjs> <module file>...
set -eu
node=$1 test=$2
shift 2
"$node" "$test" "$@"
