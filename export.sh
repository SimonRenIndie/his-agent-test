#!/bin/sh
# Prints the notes of $NOTES_FILE (default ./notes.txt) as CSV, a "# notes-export v1" format line, an id,text header, then one row per note, oldest first: export.sh [FILE] writes FILE instead and prints exported <n>.
usage() { echo "usage: export.sh [FILE]" >&2; exit 2; }
[ "$#" -le 1 ] || usage
# Byte-for-byte output, whatever the caller's locale.
LC_ALL=C
export LC_ALL
file=${NOTES_FILE:-notes.txt}
nl='
'
# Prints the physical path a write to $1 lands on: symlinks are followed link by link (at most 40, the Linux limit), even to a
# target that does not exist yet, then the directory is resolved with pwd -P. Fails when that directory does not exist.
# Command substitution drops trailing newlines, which a file name may end in, so every captured value carries a "." sentinel:
# the inner ones are stripped, the printed path keeps it (callers only compare two such paths).
where() {
  f=$1 hops=0
  while [ -h "$f" ] && [ "$hops" -lt 40 ]; do
    to=$(readlink -- "$f" && echo .) || return 1
    to=${to%"$nl."}
    case $to in /*) ;; *) case $f in */*) to=${f%/*}/$to ;; esac ;; esac
    f=$to hops=$((hops + 1))
  done
  case $f in
    */*) dir=${f%/*} base=${f##*/} ;;
    *) dir=. base=$f ;;
  esac
  # cd reads a bare "-" as $OLDPWD, a leading "-" as an option and looks a plain relative name up in CDPATH; a ./ prefix stops all three.
  case $dir in
    '') dir=/ ;;
    /*) ;;
    *) dir=./$dir ;;
  esac
  dir=$(cd -P "$dir" 2>/dev/null && pwd -P && echo .) || return 1
  dir=${dir%"$nl."}
  printf '%s/%s.' "$dir" "$base"
}
if [ "$#" -eq 1 ]; then
  out=$1
  # Export never writes the store. -ef only matches files that exist (and catches hard links), so a store not created yet is matched by
  # the physical path a write would land on.
  path=$(where "$out")
  for s in "$file" "$file.lastid"; do
    if [ "$out" -ef "$s" ] || { [ -n "$path" ] && [ "$path" = "$(where "$s")" ]; }; then
      echo "FILE is the notes store" >&2
      exit 2
    fi
  done
fi
# A stored line is "<id>: <text>"; the text is everything after the first ": ". A line without ": " (only a hand edit makes one)
# has an empty id and is all text. The text is quoted only when it holds a comma or a double quote.
# One pass prints the format line, the header, the rows and then the row count on a last line of its own.
[ -f "$file" ] && in=$file || in=/dev/null
csv=$(awk '
  BEGIN { print "# notes-export v1"; print "id,text" }
  {
    i = index($0, ": ")
    if (i) { id = substr($0, 1, i - 1); text = substr($0, i + 2) } else { id = ""; text = $0 }
    if (text ~ /[",]/) { gsub(/"/, "\"\"", text); text = "\"" text "\"" }
    print id "," text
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
