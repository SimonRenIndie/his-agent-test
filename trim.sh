#!/bin/sh
# Deletes every note except the newest N: trim.sh N [--yes]; --yes is required when more than one note would be deleted; stored in $NOTES_FILE (default ./notes.txt).
usage() { echo "usage: trim.sh N [--yes]" >&2; exit 2; }
file=${NOTES_FILE:-notes.txt}
[ "$#" -ge 1 ] && [ "$#" -le 2 ] || usage
# Only the plain decimal form of N is accepted, so 0, 01, +1 or " 1" are usage errors, as for note ids in notes.sh.
case $1 in ''|0*|*[!0-9]*) usage ;; esac
[ "$#" -eq 1 ] || [ "$2" = --yes ] || usage
# k is how many of the oldest notes go; notes are stored oldest first.
k=0
if [ -f "$file" ]; then
  k=$(n=$1 awk 'END { k = NR - ENVIRON["n"]; print (k > 0 ? k : 0) }' < "$file") || exit 1
fi
if [ "$k" -gt 1 ] && [ "$#" -eq 1 ]; then
  echo "would delete $k"
  exit 0
fi
if [ "$k" -gt 0 ]; then
  # Write the remaining notes next to the notes file, then mv it over, so an interrupted trim never leaves a half-written file.
  # The id counter in $file.lastid is left alone, so ids are never reused.
  tmp=$file.tmp.$$
  trap 'rm -f "$tmp"' EXIT
  trap 'exit 1' HUP INT TERM
  (set -C; k=$k awk 'NR > ENVIRON["k"]' < "$file" > "$tmp") || exit 1
  mv -f "$tmp" "$file" || exit 1
fi
echo "trimmed $k"
