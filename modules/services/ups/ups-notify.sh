#!/bin/sh

for tty in /dev/tty* /dev/pts/* /dev/vcs*; do echo "$*" > $tty; done
