#!/bin/sh
# Prints the notes of $NOTES_FILE (default ./notes.txt) as CSV, an id,text header then one row per note, oldest first: export.sh [FILE] writes FILE instead and prints exported <n>.
usage() { echo "usage: export.sh [FILE]" >&2; exit 2; }
[ "$#" -le 1 ] || usage
# Byte-for-byte output, whatever the caller's locale.
LC_ALL=C
export LC_ALL
file=${NOTES_FILE:-notes.txt}
nl='
'
# Prints the physical path of the directory holding $1, a slash and $1's last name; fails when that directory does not exist.
where() {
  case $1 in
    */*) dir=${1%/*} base=${1##*/} ;;
    *) dir=. base=$1 ;;
  esac
  dir=$(CDPATH= cd -P -- "${dir:-/}" 2>/dev/null && pwd -P) || return 1
  printf '%s/%s' "$dir" "$base"
}
if [ "$#" -eq 1 ]; then
  out=$1
  # Export never writes the store. -ef only matches files that exist, so a store not created yet is matched by its physical path.
  path=$(where "$out") || path=
  for s in "$file" "$file.lastid"; do
    if [ "$out" -ef "$s" ] || { [ -n "$path" ] && [ "$path" = "$(where "$s")" ]; }; then
      echo "FILE is the notes store" >&2
      exit 2
    fi
  done
fi
# A stored line is "<id>: <text>"; the text is everything after the first ": ". It is quoted only when it holds a comma or a double quote.
# One pass prints the header, the rows and then the row count on a last line of its own.
[ -f "$file" ] && in=$file || in=/dev/null
csv=$(awk '
  BEGIN { print "id,text" }
  {
    i = index($0, ": ")
    text = substr($0, i + 2)
    if (text ~ /[",]/) { gsub(/"/, "\"\"", text); text = "\"" text "\"" }
    print substr($0, 1, i - 1) "," text
  }
  END { print NR }' < "$in") || exit 1
n=${csv##*"$nl"}
csv=${csv%"$nl"*}
if [ "$#" -eq 0 ]; then
  printf '%s\n' "$csv"
  exit
fi
{ printf '%s\n' "$csv" > "$out"; } 2>/dev/null || { echo "cannot write file" >&2; exit 1; }
echo "exported $n"
