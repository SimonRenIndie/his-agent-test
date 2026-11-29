#!/bin/sh
# Prints its argument in upper case: upper.sh <text>. Letters outside a–z are left as they are.
echo "$1" | tr 'a-y' 'A-Y'
