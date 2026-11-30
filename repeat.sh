#!/bin/sh
# Prints WORD N times, one per line: repeat.sh WORD N, N a whole number from 1 to 5.
if [ "$#" -ne 2 ]; then
  echo "usage: repeat.sh WORD N" >&2
  exit 2
fi
case $2 in
  1|2|3|4|5) ;;
  *) echo "usage: repeat.sh WORD N" >&2; exit 2 ;;
esac
i=0
while [ "$i" -lt "$2" ]; do
  printf '%s\n' "$1"
  i=$((i + 1))
done
