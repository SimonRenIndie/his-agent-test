#!/bin/sh
# Runs every check; exits non-zero on the first failure.
fail() { echo "FAIL: $1"; exit 1; }
t=$(mktemp -d)
[ "$(sh greet.sh Ann)" = "Hello, Ann!" ] || fail "AC2: greet with a name"
[ "$(sh greet.sh)" = "Hello, world!" ] || fail "AC1: greet with no name"
printf 'a\nb\n' > "$t/two.txt"
[ "$(sh count.sh "$t/two.txt")" = "2" ] || fail "AC2 count two lines with trailing newline"
[ "$(sh upper.sh hello there)" = "HELLO THERE" ] || fail "AC1 upper several words"
[ "$(sh upper.sh abc)" = "ABC" ] || fail "AC2 upper a single word"
[ "$(sh upper.sh zebra quiz-9 a_b)" = "ZEBRA QUIZ-9 A_B" ] || fail "AC3 upper every a-z letter and leave other characters"
printf 'a\nb' > "$t/two-no-nl.txt"
[ "$(sh count.sh "$t/two-no-nl.txt")" = "2" ] || fail "AC1 count two lines without trailing newline"
printf 'a\nb\nc' > "$t/x=1"
[ "$(cd "$t" && sh "$OLDPWD/count.sh" x=1 < /dev/null)" = "3" ] || fail "AC2 count a file named like a name=value assignment"
[ -n "$(sh count.sh < /dev/null 2>&1)" ] && [ "$(sh count.sh < /dev/null 2>/dev/null)" = "" ] || fail "count with no argument reports an error instead of reading stdin"
# repeat.sh
for n in 1 2 5; do
  i=0; : > "$t/want"
  while [ "$i" -lt "$n" ]; do echo hi >> "$t/want"; i=$((i + 1)); done
  sh repeat.sh hi "$n" > "$t/out" 2> "$t/err"; rc=$?
  cmp -s "$t/out" "$t/want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "AC1 repeat prints the word $n times, one per line, exit 0, no stderr"
done
printf '%s\n' "usage: repeat.sh WORD N" > "$t/usage"
for n in 0 6 two 1.5 -1 01 "" +2 " 2"; do
  sh repeat.sh hi "$n" > "$t/out" 2> "$t/err"; rc=$?
  [ ! -s "$t/out" ] && cmp -s "$t/err" "$t/usage" && [ "$rc" = 2 ] || fail "AC2 repeat rejects bad N '$n' with the usage line and exit 2"
done
sh repeat.sh hi > "$t/out" 2> "$t/err"; rc=$?
[ ! -s "$t/out" ] && cmp -s "$t/err" "$t/usage" && [ "$rc" = 2 ] || fail "AC2 repeat rejects a missing N with the usage line and exit 2"
printf -- '-n\n-n\n' > "$t/want"
sh repeat.sh -n 2 > "$t/out" 2> "$t/err"; rc=$?
cmp -s "$t/out" "$t/want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "AC3 repeat prints a WORD that looks like an option unchanged"
printf 'a b\na b\n' > "$t/want"
sh repeat.sh "a b" 2 > "$t/out" 2> "$t/err"; rc=$?
cmp -s "$t/out" "$t/want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "AC3 repeat prints a WORD with a space unchanged"
printf '\n\n' > "$t/want"
sh repeat.sh "" 2 > "$t/out" 2> "$t/err"; rc=$?
cmp -s "$t/out" "$t/want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "AC3 repeat prints an empty WORD as empty lines"
sh repeat.sh > "$t/out" 2> "$t/err"; rc=$?
[ ! -s "$t/out" ] && cmp -s "$t/err" "$t/usage" && [ "$rc" = 2 ] || fail "AC3 repeat rejects no arguments with the usage line and exit 2"
sh repeat.sh hi 2 extra > "$t/out" 2> "$t/err"; rc=$?
[ ! -s "$t/out" ] && cmp -s "$t/err" "$t/usage" && [ "$rc" = 2 ] || fail "AC3 repeat rejects three arguments with the usage line and exit 2"
echo ok
