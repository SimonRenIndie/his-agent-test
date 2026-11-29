#!/bin/sh
# Runs every check; exits non-zero on the first failure.
fail() { echo "FAIL: $1"; exit 1; }
t=$(mktemp -d)
[ "$(sh greet.sh Ann)" = "Hello, Ann!" ] || fail "AC2: greet with a name"
[ "$(sh greet.sh)" = "Hello, world!" ] || fail "AC1: greet with no name"
[ "$(sh greet.sh "  ")" = "Hello, world!" ] || fail "AC1 greet with a name of only spaces"
[ "$(sh greet.sh "Mary Ann")" = "Hello, Mary Ann!" ] || fail "AC1 greet keeps the spaces inside a name"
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
echo ok
