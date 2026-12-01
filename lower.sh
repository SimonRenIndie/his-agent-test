#!/bin/sh
# Prints its arguments in lower case: lower.sh <text>.... Letters outside A-Z are left as they are.
if [ "$#" -eq 0 ]; then
  echo "usage: lower.sh WORD..." >&2
  exit 2
fi
echo "$*" | tr 'A-Z' 'a-z'
