#!/bin/sh
# Prints a greeting: greet.sh <name>... → "Hello, <name>!"; several names are joined "A, B and C". With no name: "Hello, world!".
[ $# -gt 0 ] || set -- world
names=$1; shift
while [ $# -gt 1 ]; do names="$names, $1"; shift; done
[ $# -eq 0 ] || names="$names and $1"
echo "Hello, $names!"
