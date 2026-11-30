#!/bin/sh
# Adds the rows of a CSV written by export.sh to the notes of $NOTES_FILE (default ./notes.txt) as new notes, in file order: import.sh FILE, prints imported <n>.
usage() { echo "usage: import.sh FILE" >&2; exit 2; }
[ "$#" -eq 1 ] || usage
# Every note is added by the notes.sh next to this script, so ids, .lastid and NOTES_FILE are handled in one place.
# There is no cd: FILE and the default ./notes.txt stay relative to the caller's directory.
case $0 in
  */*) notes=${0%/*}/notes.sh ;;
  *) notes=./notes.sh ;;
esac
if [ -d "$1" ] || [ ! -r "$1" ]; then
  echo "no such file" >&2
  exit 2
fi
tab=$(printf '\t')
{
  IFS= read -r line
  if [ "$line" != id,text ]; then
    echo "not a notes export" >&2
    exit 2
  fi
  n=0
  # A row is "<id>,<text>" and the id is ignored. A text holding a comma or a double quote is wrapped in double quotes, with every
  # inner double quote doubled. The last row may lack its newline.
  while IFS= read -r line || [ -n "$line" ]; do
    text=${line#*,}
    case $text in
      \"*\")
        rest=${text#?}
        rest=${rest%?}
        text=
        while :; do
          case $rest in
            *'""'*)
              text=$text${rest%%'""'*}'"'
              rest=${rest#*'""'}
              ;;
            *)
              text=$text$rest
              break
              ;;
          esac
        done
        ;;
    esac
    # An empty line or a text of only spaces and tabs is skipped: notes.sh add would refuse it.
    case $text in *[!" $tab"]*) ;; *) continue ;; esac
    # The text is one quoted argument, never evaluated, split or globbed; -- keeps a path starting with - from reading as an option.
    sh -- "$notes" add "$text" < /dev/null > /dev/null 2>&1 || { echo "import failed" >&2; exit 1; }
    n=$((n + 1))
  done
  echo "imported $n"
} < "$1"
