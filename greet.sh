#!/bin/sh
# Prints a greeting: greet.sh <name> → "Hello, <name>!". With no name: "Hello, world!".
name=${1:-world}
echo "Hello, $name!"
