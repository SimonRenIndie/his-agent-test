#!/bin/sh
# Prints its arguments in upper case: upper.sh <text>.... Letters outside a–z are left as they are.
if [ "$#" -eq 0 ]; then
  echo "usage: upper.sh WORD..." >&2
  exit 2
fi
echo "$*" | tr 'a-z' 'A-Z'
