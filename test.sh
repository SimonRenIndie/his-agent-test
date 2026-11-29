#!/bin/sh
# Runs every check; exits non-zero on the first failure.
fail() { echo "FAIL: $1"; exit 1; }
t=$(mktemp -d)
[ "$(sh greet.sh Ann)" = "Hello, Ann!" ] || fail "greet with a name"
printf 'a\nb\n' > "$t/two.txt"
[ "$(sh count.sh "$t/two.txt")" = "2" ] || fail "AC2 count two lines with trailing newline"
[ "$(sh upper.sh abc)" = "ABC" ] || fail "upper abc"
printf 'a\nb' > "$t/two-no-nl.txt"
[ "$(sh count.sh "$t/two-no-nl.txt")" = "2" ] || fail "AC1 count two lines without trailing newline"
echo ok
