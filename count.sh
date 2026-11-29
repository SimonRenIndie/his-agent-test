#!/bin/sh
# Prints how many lines a file has: count.sh <file>. A last line without a trailing newline still counts.
wc -l < "$1" | tr -d ' '
