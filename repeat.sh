#!/bin/sh
# Prints WORD N times, one per line.
i=0
while [ "$i" -lt "$2" ]; do
  echo "$1"
  i=$((i + 1))
done
