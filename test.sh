#!/bin/sh
# Runs every check; exits non-zero on the first failure.
fail() { echo "FAIL: $1"; exit 1; }
t=$(mktemp -d)
[ "$(sh greet.sh Ann)" = "Hello, Ann!" ] || fail "AC2: greet with a name"
[ "$(sh greet.sh)" = "Hello, world!" ] || fail "AC1: greet with no name"
printf 'a\nb\n' > "$t/two.txt"
[ "$(sh count.sh "$t/two.txt")" = "2" ] || fail "count two lines"
[ "$(sh upper.sh abc)" = "ABC" ] || fail "upper abc"
echo ok
