#!/bin/sh
# Usage: uart_run.sh qemu   <qemu-system-arm> <elf> <machine>[:<serial-index>] <line>
#        uart_run.sh renode <renode>          <elf> <repl>:<uart-path>  <line> [<hex loaded first>]
# The shared emulator UART runner (planned in #arduino n11): boots the firmware with the UART
# written to a file, passes as soon as the file contains <line>, and reports the elapsed time
# and the limit (UART_RUN_TIMEOUT seconds, default 20). Stub until n11's green.
echo "uart_run.sh: not implemented yet (#arduino n11)"
exit 2
