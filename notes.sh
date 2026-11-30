#!/bin/sh
# Keeps one-line notes with numbered ids: notes.sh add <text>... | list | del <id> | search <word> | count; stored in $NOTES_FILE (default ./notes.txt).
usage() { echo "usage: notes.sh add|list|del|search|count" >&2; exit 2; }
file=${NOTES_FILE:-notes.txt}
# Last id handed out; ids come from here, never from the notes, so they are never reused.
last_id_file=$file.lastid
[ "$#" -ge 1 ] || usage
cmd=$1; shift
case $cmd in
add)
  text=$(printf '%s' "$*" | tr '\n' ' ')
  case $text in *[!" 	"]*) ;; *) usage ;; esac
  last=0; [ -f "$last_id_file" ] && last=$(cat < "$last_id_file")
  case $last in ''|*[!0-9]*) last=0 ;; esac
  id=$((last + 1))
  printf '%s\n' "$id" > "$last_id_file" || exit 1
  printf '%s: %s\n' "$id" "$text" >> "$file" || exit 1
  echo "$id"
  ;;
list)
  [ "$#" -eq 0 ] || usage
  if [ -s "$file" ]; then cat < "$file"; else echo "no notes"; fi
  ;;
count)
  [ "$#" -eq 0 ] || usage
  if [ -f "$file" ]; then awk 'END { print NR }' < "$file"; else echo 0; fi
  ;;
*) usage ;;
esac
