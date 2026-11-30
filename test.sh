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
# notes.sh
notes="$PWD/notes.sh"
had_root_notes=no; [ -e notes.txt ] && had_root_notes=yes
nrun() { NOTES_FILE="$nf" sh "$notes" "$@" > "$t/out" 2> "$t/err"; rc=$?; }
nok() { printf '%s\n' "$@" > "$t/want"; cmp -s "$t/out" "$t/want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ]; }
[ "$(sed -n 1p notes.sh)" = "#!/bin/sh" ] || fail "notes P1: line 1 is #!/bin/sh"
l2=$(sed -n 2p notes.sh)
for w in add list del search count NOTES_FILE; do
  case $l2 in "# "*"$w"*) ;; *) fail "notes P1: line 2 is a # description naming $w" ;; esac
done
mkdir "$t/n2"; nf="$t/n2/notes"
for w in one:1 two:2 three:3; do
  nrun add "${w%:*}"; nok "${w#*:}" || fail "notes P2: add ${w%:*} prints ${w#*:}, exit 0, no stderr"
done
: > "$nf"
nrun add four; nok 4 || fail "notes P3: after emptying the notes file the next add prints 4"
mkdir -p "$t/n3/a"; echo keep > "$t/n3/keep"; nf="$t/n3/a/notes"
(cd "$t/n3" && find . ! -path './a/*' | sort > "$t/n3-before")
(cd "$t/n3" && for c in "add x" "add y" list count foo add "list z" "count z" "del 1 2" search; do
  NOTES_FILE="$nf" sh "$notes" $c > /dev/null 2>&1
done
NOTES_FILE="$nf" sh "$notes" add " " > /dev/null 2>&1)
(cd "$t/n3" && find . ! -path './a/*' | sort > "$t/n3-after")
[ "$(ls -A "$t/n3/a" | wc -l)" -eq 2 ] && [ -f "$nf" ] || fail "notes P3: the notes dir holds only the notes file and its companion"
cmp -s "$t/n3-before" "$t/n3-after" && [ "$(cat "$t/n3/keep")" = keep ] || fail "notes P3: nothing outside the notes dir changes"
mkdir "$t/n4"; nf="$t/n4/notes"
nrun count; nok 0 || fail "notes P4: count prints 0 with no notes"
nrun add first; nrun add second
nrun list; nok "1: first" "2: second" || fail "notes P4: list prints 1: first then 2: second"
nrun count; nok 2 || fail "notes P4: count prints 2 after two adds"
mkdir "$t/n5"; nf="$t/n5/notes"
nrun list; nok "no notes" || fail "notes P5: list on a missing notes file prints no notes"
nrun count; nok 0 || fail "notes P5: count on a missing notes file prints 0"
[ -z "$(ls -A "$t/n5")" ] || fail "notes P5: list and count on a missing store create no files"
: > "$nf"
nrun list; nok "no notes" || fail "notes P5: list on an empty notes file prints no notes"
nrun count; nok 0 || fail "notes P5: count on an empty notes file prints 0"
printf '%s\n' "usage: notes.sh add|list|del|search|count" > "$t/nusage"
nbad() {
  label=$1; shift; rm -rf "$t/n8"; mkdir "$t/n8"; nf="$t/n8/notes"; nrun "$@"
  [ ! -s "$t/out" ] && cmp -s "$t/err" "$t/nusage" && [ "$rc" = 2 ] && [ -z "$(ls -A "$t/n8")" ] || fail "notes AC8: $label prints only the usage line, exit 2, stores nothing"
}
tab=$(printf '\t')
nl='
'
nbad "no command"
nbad "unknown command foo" foo
nbad "add with no text" add
nbad "add with empty text" add ""
nbad "add with two empty texts" add "" ""
nbad "add with a space" add " "
nbad "add with a tab" add "$tab"
nbad "add with a newline" add "$nl"
nbad "search with no word" search
nbad "search with an empty word" search ""
nbad "search with a space" search " "
nbad "list with an extra argument" list x
nbad "count with an extra argument" count x
nbad "del with two ids" del 1 2
mkdir "$t/n8b"; nf="$t/n8b/notes"
nrun add one
(cd "$t/n8b" && ls -A && cat ./*) > "$t/n8b-before"
for c in "" " " "$tab" " $nl "; do
  nrun add "$c"
  [ ! -s "$t/out" ] && cmp -s "$t/err" "$t/nusage" && [ "$rc" = 2 ] || fail "notes AC8: rejected add on a non-empty store prints the usage line, exit 2"
done
(cd "$t/n8b" && ls -A && cat ./*) > "$t/n8b-after"
cmp -s "$t/n8b-before" "$t/n8b-after" || fail "notes AC8: a rejected add stores nothing"
nrun add two; nok 2 || fail "notes AC8: a rejected add does not consume an id"
mkdir "$t/n11" "$t/n11w"; nf="$t/n11/notes"
(cd "$t/n11w" && NOTES_FILE="$nf" sh "$notes" add hi > /dev/null)
nrun list
nok "1: hi" && [ -f "$nf" ] && [ ! -e "$t/n11w/notes.txt" ] || fail "notes AC11: NOTES_FILE holds the notes and no ./notes.txt is created"
mkdir "$t/n11u" "$t/n11o"
(unset NOTES_FILE; cd "$t/n11u" && sh "$notes" add hi > /dev/null)
[ "$(unset NOTES_FILE; cd "$t/n11u" && sh "$notes" list)" = "1: hi" ] && [ -f "$t/n11u/notes.txt" ] && [ "$(unset NOTES_FILE; cd "$t/n11o" && sh "$notes" list)" = "no notes" ] || fail "notes AC11: NOTES_FILE unset uses ./notes.txt of the current directory"
mkdir "$t/n11e"
(cd "$t/n11e" && NOTES_FILE= sh "$notes" add hi > /dev/null)
[ "$(cd "$t/n11e" && NOTES_FILE= sh "$notes" list)" = "1: hi" ] && [ -f "$t/n11e/notes.txt" ] || fail "notes AC11: NOTES_FILE empty uses ./notes.txt of the current directory"
mkdir "$t/n11a" "$t/n11b"
nf="$t/n11a/notes"; nrun add a1; nrun add a2
nf="$t/n11b/notes"; nrun add b1; nok 1 || fail "notes AC11: a second NOTES_FILE starts its own ids at 1"
nrun list; nok "1: b1" || fail "notes AC11: a second NOTES_FILE has its own notes"
nf="$t/n11a/notes"; nrun list; nok "1: a1" "2: a2" || fail "notes AC11: the first NOTES_FILE keeps its own notes"
mkdir "$t/n12"; nf="$t/n12/notes"
nrun add hello world; nrun add -n; nrun add 'a\b %s'; nrun add 'x: y'; nrun add "l1${nl}l2"
nrun list; nok "1: hello world" "2: -n" '3: a\b %s' "4: x: y" "5: l1 l2" || fail "notes AC12: text is joined by one space, stored literally, a newline becomes a space"
[ "$had_root_notes" = yes ] || [ ! -e notes.txt ] || fail "notes P6: the checks create no notes.txt in the repo root"
echo ok
