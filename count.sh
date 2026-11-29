#!/bin/sh
# Prints how many lines a file has: count.sh <file>. A last line without a trailing newline still counts.
awk 'END { print NR }' < "$1"
