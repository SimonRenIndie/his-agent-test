#!/bin/sh
# Lists every *.sh script in its own directory except test.sh, one "<name> - <line 2 description>" line each: menu.sh.
# Byte-order sorting and byte-for-byte output, whatever the caller's locale.
LC_ALL=C
export LC_ALL
CDPATH= cd -- "$(dirname -- "$0")" || exit 1
tab=$(printf '\t')
for f in *.sh; do
  [ "$f" = test.sh ] && continue
  [ -f "$f" ] || continue
  # Only line 2 is read; the script itself is never run.
  line=$(sed -n 2p < "$f")
  text=
  case $line in
    '#'*)
      text=${line#?}
      text=${text#"${text%%[!" $tab"]*}"}
      ;;
  esac
  printf '%s - %s\n' "$f" "${text:-(no description)}"
done
