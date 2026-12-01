#!/bin/sh
# Keeps one-line notes with numbered ids: notes.sh add <text>... | list | del <id> | search <word> | count | clear; stored in $NOTES_FILE (default ./notes.txt).
usage() { echo "usage: notes.sh add|list|del|search|count|clear" >&2; exit 2; }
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
del)
  [ "$#" -le 1 ] || usage
  nosuch() { echo "no such note" >&2; exit 2; }
  # Only the plain decimal form of an id is accepted, so 01, 0, +1 or " 1" never match.
  case ${1-} in ''|0*|*[!0-9]*) nosuch ;; esac
  [ -f "$file" ] && id=$1 awk 'index($0, ENVIRON["id"] ": ") == 1 { found = 1 } END { exit !found }' < "$file" || nosuch
  # Write the remaining notes next to the notes file, then mv it over, so an interrupted del never leaves a half-written file.
  tmp=$file.tmp.$$
  trap 'rm -f "$tmp"' EXIT
  trap 'exit 1' HUP INT TERM
  (set -C; id=$1 awk 'index($0, ENVIRON["id"] ": ") != 1' < "$file" > "$tmp") || exit 1
  mv -f "$tmp" "$file" || exit 1
  echo "deleted $1"
  ;;
clear)
  [ "$#" -eq 0 ] || usage
  # The id counter in $last_id_file is left alone, so ids are never reused after a clear.
  n=0
  if [ -f "$file" ]; then
    n=$(awk 'END { print NR }' < "$file")
    true > "$file" || exit 1
  fi
  echo "cleared $n"
  ;;
search)
  text=$(printf '%s' "$*" | tr '\n' ' ')
  case $text in *[!" 	"]*) ;; *) usage ;; esac
  # Literal, ASCII case-insensitive substring match on the note text only, never the id.
  [ -f "$file" ] && q=$text LC_ALL=C awk '
    { t = substr($0, index($0, ": ") + 2) }
    index(tolower(t), tolower(ENVIRON["q"])) { print; n++ }
    END { exit !n }' < "$file" || echo "no match"
  ;;
*) usage ;;
esac
