#!/bin/sh
# Prints a greeting: greet.sh <name> → "Hello, <name>!". With no name: "Hello, world!".
name=$(printf %s "$1" | tr -d " ")
name=${name:-world}
echo "Hello, $name!"
