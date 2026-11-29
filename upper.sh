#!/bin/sh
# Prints its arguments in upper case: upper.sh <text>.... Letters outside a–z are left as they are.
echo "$*" | tr 'a-z' 'A-Z'
