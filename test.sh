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
mkdir "$t/n11s"
nf="$t/n11s/a"; nrun add a1; nrun add a2
nf="$t/n11s/b"; nrun add b1; nok 1 || fail "notes AC11: a second NOTES_FILE starts its own ids at 1"
nrun list; nok "1: b1" || fail "notes AC11: a second NOTES_FILE has its own notes"
nf="$t/n11s/a"; nrun list; nok "1: a1" "2: a2" || fail "notes AC11: the first NOTES_FILE keeps its own notes"
mkdir "$t/n12"; nf="$t/n12/notes"
nrun add hello world; nrun add -n; nrun add 'a\b %s'; nrun add 'x: y'; nrun add "l1${nl}l2"
nrun list; nok "1: hello world" "2: -n" '3: a\b %s' "4: x: y" "5: l1 l2" || fail "notes AC12: text is joined by one space, stored literally, a newline becomes a space"
[ "$had_root_notes" = yes ] || [ ! -e notes.txt ] || fail "notes P6: the checks create no notes.txt in the repo root"
# notes.sh del and search
nfresh() { rm -rf "$t/$1"; mkdir "$t/$1"; nf="$t/$1/notes"; }
nsnap() { (cd "$(dirname "$nf")" && ls -A && cat ./*) > "$t/$1" 2>/dev/null; }
printf '%s\n' "no such note" > "$t/nnosuch"
nnosuch() { [ ! -s "$t/out" ] && cmp -s "$t/err" "$t/nnosuch" && [ "$rc" = 2 ]; }
nfresh d1
nrun add one; nok 1 || fail "notes AC1: add one prints 1"
nrun add two; nok 2 || fail "notes AC1: add two prints 2"
nrun add three; nok 3 || fail "notes AC1: add three prints 3"
nrun del 3
nrun add four; nok 4 || fail "notes AC1: after del 3 the next add prints 4"
nrun del 1; nrun del 2; nrun del 4
nrun list; nok "no notes" || fail "notes AC1: every note deleted"
nrun add five; nok 5 || fail "notes AC1: after every note is deleted the next add prints a never-used id"
nfresh d2
nrun add first; nrun add second
nrun list; nok "1: first" "2: second" || fail "notes AC2: list prints 1: first then 2: second"
nrun del 1
nrun list; nok "2: second" || fail "notes AC2: after del 1 list prints only 2: second"
nfresh d3
nrun list; nok "no notes" || fail "notes AC3: list on a missing notes file prints no notes"
: > "$nf"
nrun list; nok "no notes" || fail "notes AC3: list on an empty notes file prints no notes"
nrun add a; nrun add b; nrun del 1; nrun del 2
nrun list; nok "no notes" || fail "notes AC3: list prints no notes when all notes were deleted"
nfresh d4
nrun add a; nrun add b; nrun add c
nrun del 2; nok "deleted 2" || fail "notes AC4: del 2 prints deleted 2, exit 0, no stderr"
nrun list; nok "1: a" "3: c" || fail "notes AC4: del 2 leaves the other notes unchanged"
nfresh d4b
nrun add "  a\\b${tab}-n %s *  "; nrun add x
nrun del 2
nrun list; nok "1:   a\\b${tab}-n %s *  " || fail "notes AC4: del keeps a surviving note's backslash, tab and blanks byte for byte"
nfresh d4c
i=1; while [ "$i" -le 12 ]; do nrun add "n$i"; i=$((i + 1)); done
nrun del 1
nrun list; nok "2: n2" "3: n3" "4: n4" "5: n5" "6: n6" "7: n7" "8: n8" "9: n9" "10: n10" "11: n11" "12: n12" || fail "notes AC4: del 1 among 12 notes leaves notes 10 to 12"
nsnap d4c-before
nrun del 1; nnosuch || fail "notes AC5: a second del 1 prints no such note while notes 10 to 12 exist"
nsnap d4c-after
cmp -s "$t/d4c-before" "$t/d4c-after" || fail "notes AC5: a second del 1 leaves notes 10 to 12 unchanged"
nfresh d5
nrun add a; nrun add b; nrun add c; nrun del 2
nsnap d5-before
for id in 99 2 abc 1.5 01 0 -1 "" +1 " 1" "1 " 1x; do
  nrun del "$id"; nnosuch || fail "notes AC5: del '$id' prints only no such note on stderr, exit 2"
done
nrun del; nnosuch || fail "notes AC5: del with no id prints only no such note on stderr, exit 2"
nsnap d5-after
cmp -s "$t/d5-before" "$t/d5-after" || fail "notes AC5: a rejected del leaves the notes unchanged"
nfresh d5b
nrun add "x: y"
nrun del "1: x"; nnosuch || fail "notes AC5: del of an id followed by note text prints no such note"
nrun list; nok "1: x: y" || fail "notes AC5: del of an id followed by note text leaves the note"
nfresh d6
nrun add Buy MILK; nrun add milk run; nrun add tea
nrun search milk; nok "1: Buy MILK" "2: milk run" || fail "notes AC6: search milk prints 1: Buy MILK and 2: milk run"
nrun search MiLk; nok "1: Buy MILK" "2: milk run" || fail "notes AC6: search is ASCII case-insensitive"
nrun search coffee; nok "no match" || fail "notes AC6: search coffee prints no match"
nfresh d6c
nrun add "École"
NOTES_FILE="$nf" LC_ALL=C.UTF-8 sh "$notes" search "école" > "$t/out" 2> "$t/err"; rc=$?
nok "no match" || fail "notes AC6: search folds ASCII letters only, also under a UTF-8 locale"
nfresh d6b
nrun add buy milk; nrun add milk buy
nrun search buy milk; nok "1: buy milk" || fail "notes AC6: search buy milk searches for the joined phrase"
nrun search "buy${nl}milk"; nok "1: buy milk" || fail "notes AC6: search turns a newline into a space like add"
nfresh d7
nrun count; nok 0 || fail "notes AC7: count prints 0 when there are no notes"
nrun add a; nrun add b
nrun count; nok 2 || fail "notes AC7: count prints 2 after two adds"
nrun del 1
nrun count; nok 1 || fail "notes AC7: count prints 1 after one del"
nfresh d13
nrun list; nok "no notes" || fail "notes AC13: list on a missing store prints no notes"
nrun count; nok 0 || fail "notes AC13: count on a missing store prints 0"
nrun search x; nok "no match" || fail "notes AC13: search x on a missing store prints no match"
nrun del 1; nnosuch || fail "notes AC13: del 1 on a missing store prints no such note, exit 2"
[ -z "$(ls -A "$t/d13")" ] || fail "notes AC13: commands on a missing store create no file"
nfresh d14
nrun add abc
nrun search a.c; nok "no match" || fail "notes AC14: search a.c does not match abc"
nrun search '*'; nok "no match" || fail "notes AC14: search * does not match abc"
nrun add 'a.c*'
nrun search a.c; nok "2: a.c*" || fail "notes AC14: search a.c matches a.c*"
nrun search '*'; nok "2: a.c*" || fail "notes AC14: search * matches a.c*"
nfresh d14b
nrun add foo; nrun add 'x\y'
nrun search 1; nok "no match" || fail "notes AC14: search 1 does not match note 1: foo by its id"
nrun search :; nok "no match" || fail "notes AC14: search does not match the id separator"
nrun search 'x\y'; nok '2: x\y' || fail "notes AC14: a backslash is matched literally"
nfresh p1; mkdir "$t/p1w"; echo keep > "$t/p1w/keep"
nrun add a; nrun add b
ino1=$(ls -i "$nf" | awk '{ print $1 }')
(cd "$t" && find . ! -path ./p1 ! -path './p1/*' ! -path './p1-*' | sort > "$t/p1-before")
mkdir "$t/p1-bin"; realmv=$(command -v mv)
printf '%s\n' '#!/bin/sh' 'for a; do src=$last; last=$a; done' "printf '%s\\n' \"\$src\" > '$t/p1-mvsrc'" "exec '$realmv' \"\$@\"" > "$t/p1-bin/mv"
chmod +x "$t/p1-bin/mv"
(cd "$t/p1w" && PATH="$t/p1-bin:$PATH" NOTES_FILE="$nf" TMPDIR="$t/p1-no-tmpdir" sh "$notes" del 1 > /dev/null) || fail "notes P1: del works without a usable TMPDIR, its temp file sits in the notes dir"
# A shell whose mv is a builtin (busybox) never runs the PATH shim, so this check needs mv to be a file.
case $realmv in /*) [ -f "$t/p1-mvsrc" ] && [ "$(dirname "$(cat "$t/p1-mvsrc")")" = "$t/p1" ] || fail "notes P1: del moves its temp file from the notes dir over the notes file" ;; esac
(cd "$t" && find . ! -path ./p1 ! -path './p1/*' ! -path './p1-*' | sort > "$t/p1-after")
cmp -s "$t/p1-before" "$t/p1-after" || fail "notes P1: del creates nothing outside the notes dir"
ino2=$(ls -i "$nf" | awk '{ print $1 }')
nrun list; nok "2: b" || fail "notes P1: del keeps the other notes"
[ "$ino1" != "$ino2" ] || fail "notes P1: del replaces the notes file with mv instead of rewriting it in place"
[ "$(ls -A "$t/p1" | wc -l)" -eq 2 ] || fail "notes P1: after del the notes dir holds only the notes file and its companion"
[ "$(ls -A "$t/p1w")" = keep ] && [ "$(cat "$t/p1w/keep")" = keep ] || fail "notes P1: del writes nothing outside the notes dir"
nfresh p2
nrun add a; nrun add b; cp "$nf.lastid" "$t/p2-last"
nrun del 2; nrun del 1; nrun del 2
cmp -s "$nf.lastid" "$t/p2-last" || fail "notes P2: del never lowers or resets the id counter"
nfresh p2b
nrun search x; nrun del 1; nrun del abc; nrun del
[ -z "$(ls -A "$t/p2b")" ] || fail "notes P2: search and a rejected del on a missing store create neither file"
for s in new old; do
  nfresh p3; [ "$s" = old ] && nrun add one
  nsnap p3-before
  for c in "search" "search ''" "search ' '" "search '$tab'" "search '$nl'" "search '' ''" "del 1 2"; do
    eval "nrun $c"
    [ ! -s "$t/out" ] && cmp -s "$t/err" "$t/nusage" && [ "$rc" = 2 ] || fail "notes P3: $c on a $s store prints only the usage line, exit 2"
  done
  nsnap p3-after
  cmp -s "$t/p3-before" "$t/p3-after" || fail "notes P3: a usage error on a $s store stores nothing"
done
nfresh p3b; nrun del; nnosuch || fail "notes P3: a bare del prints no such note"
[ "$(sed -n 2p notes.sh)" = "# Keeps one-line notes with numbered ids: notes.sh add <text>... | list | del <id> | search <word> | count; stored in \$NOTES_FILE (default ./notes.txt)." ] || fail "notes P4: line 2 of notes.sh is unchanged"
nfresh p4; nrun; cmp -s "$t/err" "$t/nusage" || fail "notes P4: the usage line text is unchanged"
# menu.sh
menu="$PWD/menu.sh"
mrun() { "$@" > "$t/out" 2> "$t/err"; rc=$?; }
mok() { printf '%s\n' "$@" > "$t/want"; cmp -s "$t/out" "$t/want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ]; }
mdesc() { sed -n 2p "$1" | sed "s/^#[ $tab]*//"; }
mfix() { md="$t/$1"; mkdir "$md"; cp "$menu" "$md/menu.sh"; mline="menu.sh - $(mdesc "$menu")"; }
mscript() { printf '#!/bin/sh\n%s\n' "$2" > "$md/$1"; }
: > "$t/want9"
for s in count export greet import menu notes repeat upper; do
  printf '%s - %s\n' "$s.sh" "$(mdesc "$s.sh")" >> "$t/want9"
done
mrun sh menu.sh
cmp -s "$t/out" "$t/want9" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "menu AC9: lists the eight scripts in byte order as <name> - <line 2 text>, exit 0, no stderr"
grep -q '^test\.sh' "$t/out" && fail "menu AC9: test.sh is not listed"
mrun sh -c 'cd / && sh "$1"' sh "$menu"
cmp -s "$t/out" "$t/want9" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "menu AC9: output is identical when run from another directory"
mkdir -p "$t/mcd/sub" "$t/cdp/sub"; md="$t/mcd/sub"; cp "$menu" "$md/menu.sh"; mscript a.sh "# a"; printf '#!/bin/sh\n# decoy\n' > "$t/cdp/sub/decoy.sh"
mrun sh -c 'cd "$1" && CDPATH="$2" sh sub/menu.sh' sh "$t/mcd" "$t/cdp"
mok "a.sh - a" "menu.sh - $(mdesc "$menu")" || fail "menu AC9: reads the directory containing menu.sh even when CDPATH is set"
mfix m9; mscript a.sh "# a"; mscript B.sh "# B"; mscript _x.sh "# x"
mrun sh "$md/menu.sh"; mok "B.sh - B" "_x.sh - x" "a.sh - a" "$mline" || fail "menu AC9: names are sorted in byte order"
mfix m10
mscript n1.sh "echo hi"; mscript n2.sh "#"; printf '#!/bin/sh\n' > "$md/n3.sh"; mscript n4.sh " # x"
mscript n5.sh "#  $tab "; : > "$md/n6.sh"; mscript n7.sh "#${tab}foo  bar $tab"; mscript n8.sh "##x"
printf '#!/bin/sh' > "$md/n9.sh"
mrun sh "$md/menu.sh"
mok "$mline" "n1.sh - (no description)" "n2.sh - (no description)" "n3.sh - (no description)" "n4.sh - (no description)" \
  "n5.sh - (no description)" "n6.sh - (no description)" "n7.sh - foo  bar $tab" "n8.sh - #x" "n9.sh - (no description)" ||
  fail "menu AC10: a line 2 that is missing, not a comment, only # or only # and blanks shows (no description); otherwise the text after # and blanks is printed as it is"
[ "$(sed -n 1p menu.sh)" = "#!/bin/sh" ] && [ "$(sed -n 1p notes.sh)" = "#!/bin/sh" ] || fail "menu AC15: menu.sh and notes.sh have #!/bin/sh on line 1"
[ -n "$(mdesc menu.sh)" ] && [ -n "$(mdesc notes.sh)" ] && [ "$(sed -n 2p menu.sh | cut -c1)" = "#" ] && [ "$(sed -n 2p notes.sh | cut -c1)" = "#" ] || fail "menu AC15: menu.sh and notes.sh have a # description on line 2"
mrun sh menu.sh
grep -q '^menu\.sh - .' "$t/out" && grep -q '^notes\.sh - .' "$t/out" && ! grep -q '^\(menu\|notes\)\.sh - (no description)$' "$t/out" || fail "menu AC15: the menu shows a real description for menu.sh and notes.sh"
mfix m16; cp greet.sh "$md/greet.sh"
mscript u.sh '# arrow → here é'; mscript b.sh '# back\slash \n \\ %s %d %%'; mscript d.sh '# -n -e leading dash'
gline="greet.sh - $(mdesc greet.sh)"
mrun sh "$md/menu.sh"
mok 'b.sh - back\slash \n \\ %s %d %%' "d.sh - -n -e leading dash" "$gline" "$mline" "u.sh - arrow → here é" || fail "menu AC16: non-ASCII, backslashes, % and a leading - are printed unchanged"
mrun env LC_ALL=C sh "$md/menu.sh"
mok 'b.sh - back\slash \n \\ %s %d %%' "d.sh - -n -e leading dash" "$gline" "$mline" "u.sh - arrow → here é" || fail "menu AC16: descriptions are printed unchanged under LC_ALL=C"
mfix m17; mkdir "$md/sub" "$md/x.sh"
mscript sub/inner.sh "# inner"; mscript plain "# plain"; mscript test.sh "# tests"; mscript .x.sh "# hidden"; mscript w.sh.bak "# backup"
ln -s missing.sh "$md/y.sh"; ln -s sub/inner.sh "$md/z.sh"
mrun sh "$md/menu.sh"
mok "$mline" "z.sh - inner" || fail "menu AC17: only regular *.sh files directly in the directory are listed, except test.sh and hidden files; a symlink to a script is listed under its own name"
mfix m18; mscript a.sh "# a"
mrun sh "$md/menu.sh"; cp "$t/out" "$t/noargs"
mrun sh "$md/menu.sh" -x foo '*' ""
cmp -s "$t/out" "$t/noargs" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "menu AC18: arguments are ignored, output identical to no arguments, exit 0"
mfix mp1
printf '#!/bin/sh\n# boom\n: > "%s"\n' "$t/p1-ran" > "$md/boom.sh"; chmod +x "$md/boom.sh"
mscript sub.sh '# $(: > p1-sub) `: > p1-bt`'
mrun sh "$md/menu.sh"
mok "boom.sh - boom" "$mline" 'sub.sh - $(: > p1-sub) `: > p1-bt`' && [ ! -e "$t/p1-ran" ] && [ ! -e "$md/p1-sub" ] && [ ! -e "$md/p1-bt" ] &&
  [ ! -e p1-sub ] && [ ! -e p1-bt ] || fail "menu P1: a listed script is never run, sourced or evaluated"
md="$t/my dir"; mkdir "$md"; cp "$menu" "$md/menu.sh"; mscript "a b.sh" "# spaced name"
mrun sh -c 'cd "$1" && sh menu.sh' sh "$md"
mok "a b.sh - spaced name" "$mline" || fail "menu P2: a directory and a script with spaces in their names work"
cp "$t/out" "$t/p2-here"
mrun sh -c 'cd / && sh "$1"' sh "$md/menu.sh"
cmp -s "$t/out" "$t/p2-here" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "menu P2: output from / is identical to output from the directory with spaces"
# export.sh
xsh="$PWD/export.sh"
xrun() { NOTES_FILE="$nf" sh "$xsh" "$@" > "$t/out" 2> "$t/err"; rc=$?; }
xcd() { xd=$1; shift; (cd "$xd" && NOTES_FILE="$nf" sh "$xsh" "$@") > "$t/out" 2> "$t/err"; rc=$?; }
xin() { xd=$1; shift; (unset NOTES_FILE; cd "$xd" && sh "$xsh" "$@") > "$t/out" 2> "$t/err"; rc=$?; }
xfail() { printf '%s\n' "$1" > "$t/want"; [ ! -s "$t/out" ] && cmp -s "$t/err" "$t/want" && [ "$rc" = "$2" ]; }
xstore() { xfail "FILE is the notes store" 2; }
dsnap() { (cd "$1" && ls -A && cat ./*) > "$t/$2" 2>/dev/null; }
[ "$(sed -n 1p export.sh)" = "#!/bin/sh" ] || fail "export P1: line 1 is #!/bin/sh"
case $(sed -n 2p export.sh) in "# "?*) ;; *) fail "export P1: line 2 is a # description" ;; esac
mrun sh menu.sh
grep -q '^export\.sh - .' "$t/out" && ! grep -q '^export\.sh - (no description)$' "$t/out" || fail "export P1: the menu shows a real description for export.sh"
nfresh x1
nrun add one; nrun add two; nrun add three
xrun; nok "id,text" "1,one" "2,two" "3,three" || fail "export AC1: prints id,text then 1,one 2,two 3,three, exit 0, no stderr"
mkdir "$t/x1u"
(unset NOTES_FILE; cd "$t/x1u" && sh "$notes" add one && sh "$notes" add two) > /dev/null
xin "$t/x1u"; nok "id,text" "1,one" "2,two" || fail "export AC1: NOTES_FILE unset reads ./notes.txt of the current directory"
nf=; xcd "$t/x1u"; nok "id,text" "1,one" "2,two" || fail "export AC1: NOTES_FILE empty reads ./notes.txt of the current directory"
mkdir "$t/x1a"; (cd "$t/x1a" && NOTES_FILE=x=1 sh "$notes" add one && NOTES_FILE=x=1 sh "$notes" add two) > /dev/null
nf=x=1; xcd "$t/x1a" < /dev/null; nok "id,text" "1,one" "2,two" || fail "export AC1: a NOTES_FILE named like an awk assignment (x=1) is read as the notes file"
nfresh x1n; printf '1: a\n2: b' > "$nf"
xrun; nok "id,text" "1,a" "2,b" || fail "export AC1: a last store line without a trailing newline is exported"
nfresh x1o; echo id,text > "$t/x1o-want"
i=1; while [ "$i" -le 12 ]; do nrun add "n$i"; echo "$i,n$i" >> "$t/x1o-want"; i=$((i + 1)); done
xrun; cmp -s "$t/out" "$t/x1o-want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "export AC1: notes 1 to 12 are exported oldest first, 10 to 12 after 9"
nfresh x2
nrun add one; nrun add "a, b"; nrun add 'say "hi"'; nrun add '"x", y'; nrun add plain text
xrun; nok "id,text" "1,one" '2,"a, b"' '3,"say ""hi"""' '4,"""x"", y"' "5,plain text" || fail "export AC2: a text with a comma or a double quote is quoted with its quotes doubled, others are not"
nfresh x3
xrun; nok "id,text" && [ -z "$(ls -A "$t/x3")" ] || fail "export AC3: a missing store prints only id,text, exit 0, and creates no file"
: > "$nf"
xrun; nok "id,text" && [ "$(ls -A "$t/x3")" = notes ] || fail "export AC3: an empty notes file prints only id,text, exit 0, and creates no file"
mkdir "$t/x3d"
xin "$t/x3d"; nok "id,text" && [ -z "$(ls -A "$t/x3d")" ] || fail "export AC3: NOTES_FILE unset and no ./notes.txt prints only id,text and creates no file"
mkdir "$t/x4"
printf '%s\n' "id,text" "1,one" "2,two" "3,three" > "$t/x4-want"
nf="$t/x1/notes"
xrun "$t/x4/out.csv"; nok "exported 3" && cmp -s "$t/x4/out.csv" "$t/x4-want" || fail "export AC4: FILE holds the CSV that stdout shows, stdout is only exported 3, exit 0"
{ cat "$t/x4-want" "$t/x4-want"; echo stale; } > "$t/x4/old.csv"
xrun "$t/x4/old.csv"; nok "exported 3" && cmp -s "$t/x4/old.csv" "$t/x4-want" || fail "export AC4: an existing longer FILE is overwritten with exactly the CSV"
nf="$t/x2/notes"; xrun; cp "$t/out" "$t/x4-want2"
xrun "$t/x4/q.csv"; nok "exported 5" && cmp -s "$t/x4/q.csv" "$t/x4-want2" || fail "export AC4: quoted rows are written to FILE byte for byte as on stdout"
nfresh x4e; printf 'id,text\n' > "$t/x4-want0"; echo junk > "$t/x4/e.csv"
xrun "$t/x4/e.csv"; nok "exported 0" && cmp -s "$t/x4/e.csv" "$t/x4-want0" && [ -z "$(ls -A "$t/x4e")" ] || fail "export AC4: with a missing store FILE holds only the header and stdout is exported 0"
: > "$nf"; echo junk > "$t/x4/e.csv"
xrun "$t/x4/e.csv"; nok "exported 0" && cmp -s "$t/x4/e.csv" "$t/x4-want0" || fail "export AC4: with an empty notes file FILE holds only the header and stdout is exported 0"
nfresh x10
nrun add one; nrun add two
nsnap x10-before
xrun; nsnap x10-after
nok "id,text" "1,one" "2,two" && cmp -s "$t/x10-before" "$t/x10-after" || fail "export AC10: export to stdout leaves the notes file and .lastid byte-for-byte unchanged"
xrun "$t/x10.csv"; nsnap x10-after
nok "exported 2" && cmp -s "$t/x10-before" "$t/x10-after" || fail "export AC10: export to FILE leaves the notes file and .lastid byte-for-byte unchanged"
nfresh x10b
nrun add one; nrun add two; nrun add three; : > "$nf"; nrun add four
xrun; nok "id,text" "4,four" || fail "export AC10: a notes file emptied by hand then given add four exports as 4,four"
nfresh x11; nrun add one; mkdir "$t/x11w"; echo keep > "$t/x11w/a"
nsnap x11-before; dsnap "$t/x11w" x11w-before
x11() {
  xcd "$t/x11w" "$@"; nsnap x11-after; dsnap "$t/x11w" x11w-after
  xfail "usage: export.sh [FILE]" 2 && cmp -s "$t/x11-before" "$t/x11-after" && cmp -s "$t/x11w-before" "$t/x11w-after" ||
    fail "export AC11: $# arguments print only the usage line, exit 2, and create or change no file"
}
x11 a b; x11 a b c; x11 "" ""; x11 new.csv b
mkdir "$t/x15"
(unset NOTES_FILE; cd "$t/x15" && sh "$notes" add one && sh "$notes" add two) > /dev/null
printf '%s\n' "id,text" "1,one" "2,two" > "$t/x15-want"
dsnap "$t/x15" x15-before; cp "$t/x15/notes.txt" "$t/x15-store"; cp "$t/x15/notes.txt.lastid" "$t/x15-last"
for f in notes.txt ./notes.txt "$t/x15/notes.txt" "$t/x15/../x15/notes.txt" notes.txt.lastid ./notes.txt.lastid "$t/x15/notes.txt.lastid"; do
  xin "$t/x15" "$f"; dsnap "$t/x15" x15-after
  xstore && cmp -s "$t/x15-before" "$t/x15-after" || fail "export AC15: FILE $f with the default store prints only FILE is the notes store, exit 2, store unchanged"
done
mkdir -p "$t/x15b/a"; nf="$t/x15b/a/notes"; nrun add one; nrun add two
dsnap "$t/x15b/a" x15b-before; cp "$t/x15b/a/notes" "$t/x15b-notes"
for f in "$nf" "$nf.lastid" a/notes ./a/notes a/../a/notes.lastid; do
  xcd "$t/x15b" "$f"; dsnap "$t/x15b/a" x15b-after
  xstore && cmp -s "$t/x15b-before" "$t/x15b-after" || fail "export AC15: FILE $f with NOTES_FILE=$nf prints only FILE is the notes store, exit 2, store unchanged"
done
nf=a/notes
for f in "$t/x15b/a/notes" "$t/x15b/a/notes.lastid" ./a/notes; do
  xcd "$t/x15b" "$f"; dsnap "$t/x15b/a" x15b-after
  xstore && cmp -s "$t/x15b-before" "$t/x15b-after" || fail "export AC15: FILE $f with the relative NOTES_FILE=a/notes is refused as the notes store"
done
xin "$t/x15" notes.csv; nok "exported 2" && cmp -s "$t/x15/notes.csv" "$t/x15-want" || fail "export AC15: FILE notes.csv next to the default store is written as in AC4"
xin "$t/x15" notes.txt.lastid.bak; nok "exported 2" && cmp -s "$t/x15/notes.txt.lastid.bak" "$t/x15-want" || fail "export AC15: FILE notes.txt.lastid.bak next to the store is written as in AC4"
cmp -s "$t/x15/notes.txt" "$t/x15-store" && cmp -s "$t/x15/notes.txt.lastid" "$t/x15-last" || fail "export AC15: writing a FILE next to the store leaves the store unchanged"
mkdir "$t/x15l"; ln -s ../x15/notes.txt "$t/x15l/alias.csv"; ln "$t/x15/notes.txt.lastid" "$t/x15l/hard.csv"
for f in "$t/x15l/alias.csv" "$t/x15l/hard.csv"; do
  xin "$t/x15" "$f"
  xstore && cmp -s "$t/x15/notes.txt" "$t/x15-store" && cmp -s "$t/x15/notes.txt.lastid" "$t/x15-last" || fail "export AC15: FILE $f, a symlink or hard link to the store, is refused as the notes store"
done
nf="$t/x15b/a/notes"; xcd "$t/x15b" a/notes.csv; nok "exported 2" && cmp -s "$t/x15b/a/notes.csv" "$t/x15-want" || fail "export AC15: FILE a/notes.csv next to NOTES_FILE=a/notes is written as in AC4"
mkdir "$t/x15n"; nf="$t/x15b/a/notes"
for f in "$t/x15b/notes" "$t/x15b/notes.lastid" "$t/x15n/notes.txt"; do
  xcd "$t/x15n" "$f"; nok "exported 2" && cmp -s "$f" "$t/x15-want" && cmp -s "$t/x15b/a/notes" "$t/x15b-notes" || fail "export AC15: FILE $f that only shares the store's name is written as in AC4"
done
mkdir "$t/x15m"; xin "$t/x15m" "$t/x15b/a/notes.txt"
nok "exported 0" && cmp -s "$t/x15b/a/notes.txt" "$t/x4-want0" || fail "export AC15: FILE notes.txt in another dir than the default store is written as in AC4"
mkdir "$t/xp3"
for f in notes.txt ./notes.txt "$t/xp3/notes.txt" notes.txt.lastid; do
  xin "$t/xp3" "$f"; xstore && [ -z "$(ls -A "$t/xp3")" ] || fail "export P3: FILE $f before the default store exists is refused as the notes store and the dir stays empty"
done
mkdir -p "$t/xp3l/real"; ln -s real "$t/xp3l/link"
nf="$t/xp3l/real/notes"
for f in "$t/xp3l/link/notes" "$t/xp3l/link/notes.lastid"; do
  xcd "$t/xp3l" "$f"; xstore && [ -z "$(ls -A "$t/xp3l/real")" ] || fail "export P3: FILE $f through a symlinked dir to the missing store is refused"
done
nf="$t/xp3l/link/notes"; xcd "$t/xp3l" "$t/xp3l/real/notes"
xstore && [ -z "$(ls -A "$t/xp3l/real")" ] || fail "export P3: FILE in the real dir of a NOTES_FILE given through a symlinked dir is refused"
mkdir "$t/xp3s"; ln -s notes.txt "$t/xp3s/alias.csv"; ln -s alias.csv "$t/xp3s/chain.csv"
for f in alias.csv chain.csv; do
  xin "$t/xp3s" "$f"; xstore && [ "$(ls -A "$t/xp3s" | tr '\n' ' ')" = "alias.csv chain.csv " ] || fail "export P3: FILE $f, a symlink leading to the missing store, is refused and creates nothing"
done
nfresh xp3d; nrun add one; rm "$nf.lastid"; cp "$nf" "$t/xp3d-notes"; ln -s ../xp3d/notes.lastid "$t/xp3l/last.csv"
xrun "$t/xp3l/last.csv"; xstore && [ ! -e "$nf.lastid" ] && cmp -s "$nf" "$t/xp3d-notes" || fail "export P3: FILE that is a symlink to the missing .lastid is refused and .lastid stays missing"
mkdir "$t/xp3t"; ln -s real-notes "$t/xp3t/notes"; nf="$t/xp3t/notes"
xrun "$t/xp3t/real-notes"; xstore && [ ! -e "$t/xp3t/real-notes" ] || fail "export P3: FILE that is the missing target of a NOTES_FILE symlink is refused"
mkdir "$t/xp3o"; ln -s elsewhere.csv "$t/xp3o/other.csv"
xin "$t/xp3o" other.csv; nok "exported 0" && cmp -s "$t/xp3o/elsewhere.csv" "$t/x4-want0" && [ ! -e "$t/xp3o/notes.txt" ] || fail "export P3: FILE that is a dangling symlink to a path other than the store is written through it as in AC4"
mkdir "$t/xp3a"; ln -s "$t/xp3a/notes.txt" "$t/xp3a/abs.csv"
for f in ./abs.csv "$t/xp3a/abs.csv"; do
  xin "$t/xp3a" "$f"; xstore && [ "$(ls -A "$t/xp3a")" = abs.csv ] || fail "export P3: FILE $f, a symlink with an absolute target to the missing store, is refused and creates nothing"
done
mkdir -p "$t/xp3r/deep/real"; ln -s deep/real "$t/xp3r/link"; ln -s ../notes.txt "$t/xp3r/deep/real/x.csv"
nf=deep/notes.txt; xcd "$t/xp3r" link/x.csv
xstore && [ ! -e "$t/xp3r/deep/notes.txt" ] && [ ! -e "$t/xp3r/notes.txt" ] || fail "export P3: FILE link/x.csv, a ../ symlink reached through a symlinked dir, to the missing store deep/notes.txt is refused"
mkdir "$t/x15nl"
(unset NOTES_FILE; cd "$t/x15nl" && sh "$notes" add one && sh "$notes" add two) > /dev/null
cp "$t/x15nl/notes.txt" "$t/x15nl-store"; cp "$t/x15nl/notes.txt.lastid" "$t/x15nl-last"
for f in "notes.txt$nl" "notes.txt.lastid$nl"; do
  xin "$t/x15nl" "$f"
  nok "exported 2" && cmp -s "$t/x15nl/$f" "$t/x15-want" && cmp -s "$t/x15nl/notes.txt" "$t/x15nl-store" && cmp -s "$t/x15nl/notes.txt.lastid" "$t/x15nl-last" ||
    fail "export AC15: FILE named like a store file plus a trailing newline, a different path next to the store, is written as in AC4"
done
mkdir "$t/xp3n"
xin "$t/xp3n" "notes.txt$nl"; nok "exported 0" && cmp -s "$t/xp3n/notes.txt$nl" "$t/x4-want0" && [ ! -e "$t/xp3n/notes.txt" ] || fail "export P3: FILE notes.txt plus a trailing newline before the store exists is written as in AC4"
mkdir "$t/xp3k"; ln -s "notes.txt$nl" "$t/xp3k/nl.csv"
xin "$t/xp3k" nl.csv; nok "exported 0" && cmp -s "$t/xp3k/notes.txt$nl" "$t/x4-want0" && [ ! -e "$t/xp3k/notes.txt" ] || fail "export P3: FILE that is a symlink to notes.txt plus a trailing newline is written through it as in AC4"
mkdir "$t/xp3m" "$t/xp3m/d" "$t/xp3m/d$nl"; nf="$t/xp3m/d/notes"
xrun "$t/xp3m/d$nl/notes"; nok "exported 0" && cmp -s "$t/xp3m/d$nl/notes" "$t/x4-want0" && [ -z "$(ls -A "$t/xp3m/d")" ] || fail "export P3: FILE in a dir named like the store's dir plus a trailing newline is written as in AC4"
mkdir -p "$t/xp3-/-"; nf=-/notes
for f in ./-/notes ./-/notes.lastid; do
  xcd "$t/xp3-" "$f"; xstore && [ -z "$(ls -A "$t/xp3-/-")" ] || fail "export P3: FILE $f with NOTES_FILE=-/notes, a store not created yet in a dir named -, is refused and nothing is created"
done
xcd "$t/xp3-" ./-/other.csv; nok "exported 0" && [ "$(ls -A "$t/xp3-/-")" = other.csv ] && cmp -s "$t/xp3-/-/other.csv" "$t/x4-want0" || fail "export P3: FILE ./-/other.csv next to the missing store in a dir named - is written as in AC4"
mkdir "$t/xp3-l"; ln -s . "$t/xp3-l/-"
xin "$t/xp3-l" -/notes.txt; xstore && [ "$(ls -A "$t/xp3-l")" = - ] || fail "export P3: FILE -/notes.txt, through a link named - to the dir of the missing default store, is refused and nothing is created"
mkdir -p "$t/xp3-d/-d"; nf=-d/notes; xcd "$t/xp3-d" ./-d/notes
xstore && [ -z "$(ls -A "$t/xp3-d/-d")" ] || fail "export P3: FILE ./-d/notes with NOTES_FILE=-d/notes, a store not created yet in a dir named -d, is refused"
mkdir -p "$t/xp3c/w/a" "$t/xp3c/decoy/a"
for p in "a/notes $t/xp3c/w/a/notes" "$t/xp3c/w/a/notes a/notes"; do
  (cd "$t/xp3c/w" && CDPATH="$t/xp3c/decoy" NOTES_FILE=${p%% *} sh "$xsh" "${p#* }") > "$t/out" 2> "$t/err"; rc=$?
  xstore && [ -z "$(ls -A "$t/xp3c/w/a")" ] && [ -z "$(ls -A "$t/xp3c/decoy/a")" ] ||
    fail "export P3: with CDPATH set to a dir that also holds a/, NOTES_FILE=${p%% *} and FILE ${p#* } (store not created yet) are matched in the current dir and refused"
done
mkdir "$t/xp3slash"; r=xp3slash-${t##*/}; nf=/$r
xcd "$t/xp3slash" "./$r"; [ ! -e "/$r" ] && nok "exported 0" && cmp -s "$t/xp3slash/$r" "$t/x4-want0" ||
  fail "export P3: NOTES_FILE /$r, a store not created yet in /, is told apart from FILE ./$r in the current dir, which is written as in AC4"
nfresh x16; nrun add one; mkdir -p "$t/x16o/adir"
nsnap x16-before
xrun "$t/x16o/nodir/out.csv"; nsnap x16-after
xfail "cannot write file" 1 && [ ! -e "$t/x16o/nodir" ] && cmp -s "$t/x16-before" "$t/x16-after" || fail "export AC16: FILE in a missing directory prints only cannot write file, exit 1, store unchanged"
xrun "$t/x16o/adir"; nsnap x16-after
xfail "cannot write file" 1 && [ -z "$(ls -A "$t/x16o/adir")" ] && cmp -s "$t/x16-before" "$t/x16-after" || fail "export AC16: FILE that is a directory prints only cannot write file, exit 1, store unchanged"
nfresh x16e; xrun "$t/x16o/nodir/out.csv"
xfail "cannot write file" 1 && [ -z "$(ls -A "$t/x16e")" ] || fail "export AC16: with a missing store an unwritable FILE prints only cannot write file and the store stays missing"
# A read-only FILE is writable for root, so that case is checked only for other users.
if [ "$(id -u)" != 0 ]; then
  nf="$t/x16/notes"; echo old > "$t/x16o/ro.csv"; chmod a-w "$t/x16o/ro.csv"
  xrun "$t/x16o/ro.csv"; xfail "cannot write file" 1 && [ "$(cat "$t/x16o/ro.csv")" = old ] || fail "export AC16: a FILE without write permission prints only cannot write file, exit 1"
  chmod u+w "$t/x16o/ro.csv"
  nfresh x16r; nrun add one; chmod a-r "$nf"; echo old > "$t/x16o/r.csv"
  xrun; [ ! -s "$t/out" ] && [ -s "$t/err" ] && [ "$rc" = 1 ] || fail "export AC1: an unreadable store prints nothing on stdout, an error on stderr, and exits 1"
  xrun "$t/x16o/r.csv"; [ ! -s "$t/out" ] && [ -s "$t/err" ] && [ "$rc" = 1 ] && [ "$(cat "$t/x16o/r.csv")" = old ] || fail "export AC4: an unreadable store prints no exported line, exits 1 and leaves FILE untouched"
  chmod u+r "$nf"
fi
# A watchdog stops export.sh after 10 seconds, so a symlink loop it never leaves fails this check instead of stalling the run.
# It stops the subshells export.sh started first: a loop inside $(...) would otherwise keep running after export.sh is gone.
xkill() { for c in $(pgrep -P "$1"); do xkill "$c"; done; kill "$1"; }
mkdir "$t/x16l"; ln -s b "$t/x16l/a"; ln -s a "$t/x16l/b"; nf="$t/x16/notes"
NOTES_FILE="$nf" sh "$xsh" "$t/x16l/a" > "$t/out" 2> "$t/err" & xpid=$!
(sleep 10; xkill "$xpid") > /dev/null 2>&1 & wpid=$!
wait "$xpid"; rc=$?; kill "$wpid" 2> /dev/null
nsnap x16-after
xfail "cannot write file" 1 && cmp -s "$t/x16-before" "$t/x16-after" || fail "export AC16: FILE that is a symlink loop prints only cannot write file, exit 1, within 10 seconds, store unchanged"
mkdir "$t/x16w"; xcd "$t/x16w" ""; nsnap x16-after
xfail "cannot write file" 1 && cmp -s "$t/x16-before" "$t/x16-after" && [ -z "$(ls -A "$t/x16w")" ] || fail "export AC16: an empty FILE argument prints only cannot write file, exit 1, store unchanged, nothing created"
nf="$t/x16-nostore/notes"; xrun "$t/x16-nofile/out.csv"
xfail "cannot write file" 1 && [ ! -e "$t/x16-nostore" ] && [ ! -e "$t/x16-nofile" ] || fail "export AC16: FILE in a missing dir, with the store's dir missing too, prints only cannot write file, exit 1"
nfresh xp2
nrun add a; nrun add b; nrun add c; nrun del 2
xrun; nok "id,text" "1,a" "3,c" || fail "export P2: after del 2 the store exports as id,text 1,a 3,c with the gap kept"
mkdir "$t/xp4"
(cd "$t/xp4" && NOTES_FILE= sh "$notes" add one && NOTES_FILE= sh "$notes" add two) > /dev/null
dsnap "$t/xp4" xp4-before
nf=; xcd "$t/xp4" out.csv; nok "exported 2" && cmp -s "$t/xp4/out.csv" "$t/x15-want" || fail "export P4: NOTES_FILE empty writes the notes of ./notes.txt to FILE"
rm -f "$t/xp4/out.csv"
for f in notes.txt ./notes.txt.lastid; do
  xcd "$t/xp4" "$f"; dsnap "$t/xp4" xp4-after
  xstore && cmp -s "$t/xp4-before" "$t/xp4-after" || fail "export P4: NOTES_FILE empty refuses $f as the notes store"
done
mkdir "$t/xp4e"; xcd "$t/xp4e" notes.txt
xstore && [ -z "$(ls -A "$t/xp4e")" ] || fail "export P4: NOTES_FILE empty refuses notes.txt before the store exists"
nfresh xp5; mkdir "$t/xp5w"; echo keep > "$t/xp5w/zz"
for n in -n 'a\b %s' 'x: y' '$(touch pwned)' '*' '  two lead and two trail  ' "tab${tab}inside" 'héllo ✓'; do nrun add "$n"; done
printf '%s\n' "id,text" "1,-n" '2,a\b %s' "3,x: y" '4,$(touch pwned)' "5,*" "6,  two lead and two trail  " "7,tab${tab}inside" "8,héllo ✓" > "$t/xp5-want"
xcd "$t/xp5w"
cmp -s "$t/out" "$t/xp5-want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "export P5: note text is exported byte for byte, unquoted and never interpreted"
for l in C C.UTF-8; do
  (cd "$t/xp5w" && NOTES_FILE="$nf" LC_ALL=$l sh "$xsh") > "$t/out" 2> "$t/err"; rc=$?
  cmp -s "$t/out" "$t/xp5-want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "export P5: the output is identical under LC_ALL=$l"
done
xcd "$t/xp5w" "$t/xp5.csv"; nok "exported 8" && cmp -s "$t/xp5.csv" "$t/xp5-want" || fail "export P5: FILE holds the same uninterpreted bytes"
[ -z "$(find "$t" -name pwned)" ] && [ ! -e pwned ] || fail "export P5: no file named pwned is created"
nfresh xp5u; printf '1: a\303(b\n2: é\377\n3: \342\202, x\n' > "$nf"
printf 'id,text\n1,a\303(b\n2,é\377\n3,"\342\202, x"\n' > "$t/xp5u-want"
for l in C.UTF-8 C; do
  NOTES_FILE="$nf" LC_ALL=$l sh "$xsh" > "$t/out" 2> "$t/err"; rc=$?
  cmp -s "$t/out" "$t/xp5u-want" && [ ! -s "$t/err" ] && [ "$rc" = 0 ] || fail "export P5: bytes that are not valid UTF-8 are exported unchanged, with empty stderr, under LC_ALL=$l"
done
nfresh xp5c; printf '1: a\nhello\n' > "$nf"
xrun; nok "id,text" "1,a" ",hello" || fail "export P5: a hand-edited store line without ': ' is exported whole as the text, with an empty id"
if [ -w /dev/full ]; then
  nf="$t/x1/notes"; xrun /dev/full
  xfail "cannot write file" 1 || fail "export P6: a write error on FILE prints only cannot write file, exit 1, and no exported line"
  # Whether the shell's printf also reports the error on stderr differs between shells (busybox stays silent), so only the status is checked.
  NOTES_FILE="$nf" sh "$xsh" > /dev/full 2> /dev/null; rc=$?
  [ "$rc" = 1 ] || fail "export P6: a write error on stdout exits 1"
fi
nfresh xp7; nrun add one; mkdir "$t/xp7o" "$t/xp7w" "$t/xp7tmp"; echo keep > "$t/xp7o/keep"; echo keep > "$t/xp7w/keep"
nsnap xp7-before
(cd "$t/xp7w" && TMPDIR="$t/xp7tmp" NOTES_FILE="$nf" sh "$xsh" ../xp7o/out.csv) > "$t/out" 2> "$t/err"; rc=$?
nsnap xp7-after
nok "exported 1" && cmp -s "$t/xp7-before" "$t/xp7-after" && [ "$(ls -A "$t/xp7o" | tr '\n' ' ')" = "keep out.csv " ] &&
  [ "$(ls -A "$t/xp7w")" = keep ] && [ -z "$(ls -A "$t/xp7tmp")" ] || fail "export P7: export to FILE creates or changes nothing but FILE, in the notes dir, FILE's dir, the current dir or TMPDIR"
xcd "$t/xp7" out.csv
nok "exported 1" && [ "$(ls -A "$t/xp7" | tr '\n' ' ')" = "notes notes.lastid out.csv " ] || fail "export P7: export to a FILE in the notes dir adds only FILE there"
[ "$had_root_notes" = yes ] || [ ! -e notes.txt ] || fail "notes P6: the export checks create no notes.txt in the repo root"
# import.sh
ish="$PWD/import.sh"
irun() { NOTES_FILE="$nf" sh "$ish" "$@" > "$t/out" 2> "$t/err" < /dev/null; rc=$?; }
[ "$(sed -n 1p import.sh)" = "#!/bin/sh" ] || fail "import P1: line 1 is #!/bin/sh"
case $(sed -n 2p import.sh) in "# "?*) ;; *) fail "import P1: line 2 is a # description" ;; esac
mrun sh menu.sh
grep -q '^import\.sh - .' "$t/out" && ! grep -q '^import\.sh - (no description)$' "$t/out" || fail "import P1: the menu shows a real description for import.sh"
nfresh i5s; nrun add one; nrun add two; nrun add three
NOTES_FILE="$nf" sh "$xsh" "$t/i5.csv" > /dev/null && [ "$(sed -n 1p "$t/i5.csv")" = id,text ] || fail "import AC5: export.sh writes the 3-note CSV the import checks use"
cp "$t/i5.csv" "$t/i5-orig"
nfresh i5
irun "$t/i5.csv"; nok "imported 3" || fail "import AC5: a 3-note export into an empty store prints only imported 3, exit 0, no stderr"
nrun list; nok "1: one" "2: two" "3: three" || fail "import AC5: list then shows the 3 texts with ids 1, 2, 3 in file order"
[ "$(cat "$nf.lastid")" = 3 ] && [ "$(ls -A "$t/i5" | tr '\n' ' ')" = "notes notes.lastid " ] || fail "import AC5: the store holds only the notes file and a .lastid of 3"
nfresh i5b; nrun add old1; nrun add old2; sed -n 1,2p "$nf" > "$t/i5b-old"
irun "$t/i5.csv"; nok "imported 3" || fail "import AC5: a 3-note export into a store with 2 notes prints only imported 3, exit 0, no stderr"
nrun list; nok "1: old1" "2: old2" "3: one" "4: two" "5: three" || fail "import AC5: into a store with 2 notes the new ids are 3, 4, 5"
sed -n 1,2p "$nf" | cmp -s - "$t/i5b-old" || fail "import AC5: the 2 old notes are byte-for-byte unchanged"
cmp -s "$t/i5.csv" "$t/i5-orig" || fail "import AC5: FILE is not changed by the import"
i6() {
  nfresh i6m; irun "$t/i6.csv"
  xfail "not a notes export" 2 && [ -z "$(ls -A "$t/i6m")" ] || fail "import AC6: $1 prints only not a notes export, exit 2, and a missing store stays missing"
  nfresh i6e; nrun add keep; nsnap i6-before; irun "$t/i6.csv"; nsnap i6-after
  xfail "not a notes export" 2 && cmp -s "$t/i6-before" "$t/i6-after" || fail "import AC6: $1 prints only not a notes export, exit 2, and leaves the store byte-for-byte unchanged"
}
: > "$t/i6.csv"; i6 "an empty file"
printf 'text,id\n1,one\n' > "$t/i6.csv"; i6 "a first line text,id"
printf '1,one\n2,two\n' > "$t/i6.csv"; i6 "a first line that is a data row"
printf '1,one' > "$t/i6.csv"; i6 "a single data row without a newline"
printf 'id,text \n1,one\n' > "$t/i6.csv"; i6 "a first line id,text with a trailing space"
printf ' id,text\n1,one\n' > "$t/i6.csv"; i6 "a first line id,text with a leading space"
printf 'ID,TEXT\n1,one\n' > "$t/i6.csv"; i6 "a first line ID,TEXT"
printf 'id,text\r\n1,one\r\n' > "$t/i6.csv"; i6 "a CRLF first line"
printf 'id,text,x\n1,one\n' > "$t/i6.csv"; i6 "a first line id,text,x"
printf '"id","text"\n1,one\n' > "$t/i6.csv"; i6 'a quoted first line "id","text"'
printf '\nid,text\n1,one\n' > "$t/i6.csv"; i6 "an empty first line before id,text"
mkdir "$t/i6s"; (cd "$t/i6s" && NOTES_FILE= sh "$notes" add one > /dev/null); dsnap "$t/i6s" i6s-before
(cd "$t/i6s" && NOTES_FILE= sh "$ish" notes.txt) > "$t/out" 2> "$t/err" < /dev/null; rc=$?; dsnap "$t/i6s" i6s-after
xfail "not a notes export" 2 && cmp -s "$t/i6s-before" "$t/i6s-after" || fail "import AC6: the notes file itself as FILE prints only not a notes export, exit 2, store unchanged"
i7() {
  nfresh i7m; irun "$2"
  xfail "no such file" 2 && [ -z "$(ls -A "$t/i7m")" ] || fail "import AC7: $1 prints only no such file, exit 2, and a missing store stays missing"
  nfresh i7e; nrun add keep; nsnap i7-before; irun "$2"; nsnap i7-after
  xfail "no such file" 2 && cmp -s "$t/i7-before" "$t/i7-after" || fail "import AC7: $1 prints only no such file, exit 2, and leaves the store unchanged"
}
i7 "a FILE that does not exist" "$t/i7-missing.csv"
mkdir "$t/i7dir"; printf 'id,text\n1,one\n' > "$t/i7dir/a.csv"
i7 "a directory as FILE" "$t/i7dir"
ln -s i7-missing.csv "$t/i7-dangling"
i7 "a dangling symlink as FILE" "$t/i7-dangling"
i7 "an empty FILE argument" ""
mkdir "$t/i7w"; nfresh i7s
(cd "$t/i7w" && NOTES_FILE="$nf" sh "$ish" -) < "$t/i7dir/a.csv" > "$t/out" 2> "$t/err"; rc=$?
xfail "no such file" 2 && [ -z "$(ls -A "$t/i7s")" ] || fail "import AC7: FILE - with no file named - prints only no such file and never reads stdin"
ln -s i7dir/a.csv "$t/i7-link"; nfresh i7l
irun "$t/i7-link"; nok "imported 1" || fail "import AC7: a symlink to a readable CSV is imported"
# A file without read permission is readable for root, so that case is checked only for other users.
if [ "$(id -u)" != 0 ]; then
  cp "$t/i7dir/a.csv" "$t/i7-unreadable.csv"; chmod a-r "$t/i7-unreadable.csv"
  i7 "a FILE that cannot be read" "$t/i7-unreadable.csv"
  chmod u+r "$t/i7-unreadable.csv"
fi
nfresh i8; printf '%s\n' 'id,text' '2,"a, b"' '3,"say ""hi"""' > "$t/i8.csv"
irun "$t/i8.csv"; nok "imported 2" || fail "import AC8: a CSV with 2,\"a, b\" and 3,\"say \"\"hi\"\"\" prints imported 2"
nrun list; nok "1: a, b" '2: say "hi"' || fail "import AC8: the quoted fields import as the notes a, b and say \"hi\""
nfresh i8b; printf '%s\n' 'id,text' '1,"""x"", y"' '2,""""' '3,"a""""b"' > "$t/i8.csv"
irun "$t/i8.csv"; nok "imported 3" || fail "import AC8: quoted fields with a comma and quotes, only a quote, or two quotes in a row print imported 3"
nrun list; nok '1: "x", y' '2: "' '3: a""b' || fail "import AC8: every doubled quote inside a quoted field becomes one quote"
nfresh i9
irun "$t/i5.csv"; nok "imported 3" || fail "import AC9: the first import of the 3-note file prints imported 3"
irun "$t/i5.csv"; nok "imported 3" || fail "import AC9: the second import of the same file prints imported 3 again"
nrun count; nok 6 || fail "import AC9: after two imports of a 3-note file count prints 6"
nrun list; nok "1: one" "2: two" "3: three" "4: one" "5: two" "6: three" || fail "import AC9: the texts appear twice in file order with ids 1-6"
printf 'id,text\n1,one\n' > "$t/i12.csv"
i12() {
  nfresh i12m; irun "$@"
  xfail "usage: import.sh FILE" 2 && [ -z "$(ls -A "$t/i12m")" ] || fail "import AC12: $# arguments ($*) print only the usage line, exit 2, and a missing store stays missing"
  nfresh i12e; nrun add keep; nsnap i12-before; irun "$@"; nsnap i12-after
  xfail "usage: import.sh FILE" 2 && cmp -s "$t/i12-before" "$t/i12-after" || fail "import AC12: $# arguments ($*) print only the usage line, exit 2, and leave the store unchanged"
}
i12; i12 "$t/i12.csv" "$t/i12.csv"; i12 "$t/i12.csv" extra; i12 "$t/i12-missing.csv" extra; i12 a b c; i12 "" ""
for h in "with" "without"; do
  if [ "$h" = with ]; then printf 'id,text\n'; else printf 'id,text'; fi > "$t/i13.csv"
  nfresh i13m; irun "$t/i13.csv"
  nok "imported 0" && [ -z "$(ls -A "$t/i13m")" ] || fail "import AC13: a CSV with only the header, $h a trailing newline, prints imported 0, exit 0, and a missing store stays missing"
  nfresh i13e; nrun add keep; nsnap i13-before; irun "$t/i13.csv"; nsnap i13-after
  nok "imported 0" && cmp -s "$t/i13-before" "$t/i13-after" || fail "import AC13: a CSV with only the header, $h a trailing newline, prints imported 0 and leaves the store unchanged"
done
nfresh i13a; printf 'id,text\n1,x' > "$t/i13.csv"
irun "$t/i13.csv"; nok "imported 1" || fail "import AC13: a last row without a trailing newline is imported, imported 1"
nrun list; nok "1: x" || fail "import AC13: the last row without a trailing newline is the note 1: x"
nfresh i13b; printf 'id,text\n1,x\n\n2, \n3,y\n' > "$t/i13.csv"
irun "$t/i13.csv"; nok "imported 2" || fail "import AC13: a blank-text row and an empty line are skipped and not counted, imported 2"
nrun list; nok "1: x" "2: y" || fail "import AC13: the skipped rows add no note and use no id, the notes are 1: x and 2: y"
nfresh i13c; printf 'id,text\n1,\n2,\t\n3, \t \n4,"  "\n5,x\n\n\n6,\t' > "$t/i13.csv"
irun "$t/i13.csv"; nok "imported 1" || fail "import AC13: empty, tab-only, mixed blank and quoted blank texts, repeated empty lines and a blank last row are skipped, imported 1"
nrun list; nok "1: x" || fail "import AC13: only the one non-blank row is stored, as 1: x"
nfresh i14a
for n in -n 'a\b %s' 'x: y' 'a, b' 'say "hi"' ' lead and trail ' 'héllo ✓'; do nrun add "$n"; done
nrun list; cp "$t/out" "$t/i14-list"
printf '%s\n' "1: -n" '2: a\b %s' "3: x: y" "4: a, b" '5: say "hi"' "6:  lead and trail " "7: héllo ✓" | cmp -s - "$t/i14-list" || fail "import AC14: the source store holds the 7 texts"
mkdir "$t/i14f"; NOTES_FILE="$nf" sh "$xsh" "$t/i14f/round.csv" > /dev/null; cp "$t/i14f/round.csv" "$t/i14-csv"
nfresh i14b; mkdir "$t/i14w" "$t/i14tmp"; echo keep > "$t/i14w/keep"
(cd "$t/i14w" && TMPDIR="$t/i14tmp" NOTES_FILE="$nf" sh "$ish" "$t/i14f/round.csv") > "$t/out" 2> "$t/err" < /dev/null; rc=$?
nok "imported 7" || fail "import AC14: the round-trip CSV prints imported 7, exit 0, no stderr"
nrun list; cmp -s "$t/out" "$t/i14-list" || fail "import AC14: list reads back the 7 texts unchanged, in the same order, with ids 1..7"
cmp -s "$t/i14f/round.csv" "$t/i14-csv" && [ "$(ls -A "$t/i14f")" = round.csv ] || fail "import AC14: FILE and its dir are left byte-for-byte unchanged"
[ "$(ls -A "$t/i14b" | tr '\n' ' ')" = "notes notes.lastid " ] && [ "$(ls -A "$t/i14w")" = keep ] && [ "$(cat "$t/i14w/keep")" = keep ] && [ -z "$(ls -A "$t/i14tmp")" ] ||
  fail "import AC14: the import writes only the notes file and .lastid in the NOTES_FILE dir, nothing in the current dir or TMPDIR"
nrun add z; nok 8 || fail "import AC14: after the import notes.sh add z prints 8"
# A watchdog stops import.sh after 10 seconds, so an import that keeps reading back the notes it adds to FILE fails the check
# instead of stalling the run.
iwatch() {
  wd=$1; shift
  (cd "$wd" && NOTES_FILE="$nf" sh "$ish" "$@") > "$t/out" 2> "$t/err" < /dev/null & ipid=$!
  (sleep 10; xkill "$ipid") > /dev/null 2>&1 & wpid=$!
  wait "$ipid"; rc=$?; kill "$wpid" 2> /dev/null
}
mkdir "$t/i14s"; cp "$t/i5.csv" "$t/i14s/data.csv"; cp "$t/i5.csv" "$t/i14s/data.csv.lastid"; cp "$t/i5.csv" "$t/i14s/notes.txt"
ln -s data.csv "$t/i14s/alias.csv"; ln "$t/i14s/data.csv" "$t/i14s/hard.csv"
dsnap "$t/i14s" i14s-before
for c in "data.csv:data.csv" "data.csv:$t/i14s/data.csv" "$t/i14s/data.csv:./data.csv" "data.csv:alias.csv" "data.csv:hard.csv" "data.csv:data.csv.lastid" ":notes.txt"; do
  nf=${c%%:*}; iwatch "$t/i14s" "${c#*:}"; dsnap "$t/i14s" i14s-after
  xstore && cmp -s "$t/i14s-before" "$t/i14s-after" ||
    fail "import AC14: FILE ${c#*:} with NOTES_FILE=$nf, the notes file or its .lastid, prints only FILE is the notes store, exit 2, within 10 seconds, and is left unchanged"
done
mkdir "$t/i14n"; cp "$t/i5.csv" "$t/i14n/data.csv"; nf="$t/i14s/other/data.csv"; mkdir "$t/i14s/other"
iwatch "$t/i14n" data.csv; nok "imported 3" && cmp -s "$t/i14n/data.csv" "$t/i5.csv" || fail "import AC14: FILE that only shares the store's name in another dir is imported and left unchanged"
mkdir -p "$t/i17/store"; nf="$t/i17/store"
printf 'id,text\n1,one\n2,two\n3,three\n' > "$t/i17.csv"; cp "$t/i17.csv" "$t/i17-orig"
irun "$t/i17.csv"
xfail "import failed" 1 && cmp -s "$t/i17.csv" "$t/i17-orig" || fail "import AC17: NOTES_FILE set to a directory prints only import failed, exit 1, and leaves FILE unchanged"
mkdir "$t/i18"
(cd "$t/i18" && NOTES_FILE= sh "$ish" "$t/i5.csv") > "$t/out" 2> "$t/err" < /dev/null; rc=$?
nok "imported 3" || fail "import AC18: NOTES_FILE empty, import.sh run in an empty dir prints imported 3"
printf '%s\n' "1: one" "2: two" "3: three" | cmp -s - "$t/i18/notes.txt" && [ "$(ls -A "$t/i18" | tr '\n' ' ')" = "notes.txt notes.txt.lastid " ] ||
  fail "import AC18: NOTES_FILE empty, ./notes.txt of the current dir holds the imported notes"
(cd "$t/i18" && NOTES_FILE= sh "$xsh") > "$t/out" 2> "$t/err"; rc=$?
nok "id,text" "1,one" "2,two" "3,three" || fail "import AC18: NOTES_FILE empty, export.sh then prints the imported notes"
mkdir "$t/i18u"
(unset NOTES_FILE; cd "$t/i18u" && sh "$ish" "$t/i5.csv") > "$t/out" 2> "$t/err" < /dev/null; rc=$?
nok "imported 3" && printf '%s\n' "1: one" "2: two" "3: three" | cmp -s - "$t/i18u/notes.txt" || fail "import AC18: NOTES_FILE unset imports into ./notes.txt of the current dir, like empty"
mkdir "$t/ip2w"; echo keep > "$t/ip2w/zz"
printf '%s\n' 'id,text' '1,$(touch pwned)' '2,*' '3,a\b' '4,-n' "5,tab${tab}inside" '6,  two lead and two trail  ' > "$t/ip2.csv"
printf '%s\n' '1: $(touch pwned)' '2: *' '3: a\b' '4: -n' "5: tab${tab}inside" '6:   two lead and two trail  ' > "$t/ip2-want"
for l in C.UTF-8 C; do
  nfresh "ip2-$l"
  (cd "$t/ip2w" && NOTES_FILE="$nf" LC_ALL=$l sh "$ish" "$t/ip2.csv") > "$t/out" 2> "$t/err" < /dev/null; rc=$?
  nok "imported 6" || fail "import P2: the 6 rows print imported 6, exit 0, no stderr, under LC_ALL=$l"
  nrun list; cmp -s "$t/out" "$t/ip2-want" || fail "import P2: list shows the 6 texts byte for byte, never interpreted, under LC_ALL=$l"
done
[ -z "$(find "$t" -name pwned)" ] && [ ! -e pwned ] && [ "$(ls -A "$t/ip2w")" = zz ] || fail "import P2: no file named pwned is created and the current dir is unchanged"
printf 'id,text\n1,a\303(b\n2,é\377\n3,"\342\202, x"\n4,a\303\n5,\342\202\n6,x\n' > "$t/ip2u.csv"
printf '1: a\303(b\n2: é\377\n3: \342\202, x\n4: a\303\n5: \342\202\n6: x\n' > "$t/ip2u-want"
for l in C.UTF-8 C; do
  nfresh "ip2u-$l"
  NOTES_FILE="$nf" LC_ALL=$l sh "$ish" "$t/ip2u.csv" > "$t/out" 2> "$t/err" < /dev/null; rc=$?
  nok "imported 6" || fail "import P2: texts with bytes that are not valid UTF-8, also at the end of a row, print imported 6, no stderr, under LC_ALL=$l"
  nrun list; cmp -s "$t/out" "$t/ip2u-want" || fail "import P2: texts with bytes that are not valid UTF-8 are stored unchanged under LC_ALL=$l"
done
# The stub stands in for notes.sh next to the copy of import.sh: it logs each call, reads all of its stdin (so a call handed the CSV
# would swallow the rows after it), fails the second call and hands the others to the real notes.sh. Decoys in the current dir and
# on PATH record whether they ever ran.
mkdir -p "$t/ip3/imp" "$t/ip3/cwd" "$t/ip3/bin"; cp "$ish" "$t/ip3/imp/import.sh"
printf '%s\n' 'printf "%s %s\n" "$#" "$*" >> "$IP3_LOG"' 'cat > /dev/null' '[ "$(wc -l < "$IP3_LOG")" -eq 2 ] && exit 1' 'exec sh "$IP3_REAL" "$@"' > "$t/ip3/imp/notes.sh"
printf '%s\n' ': > "$IP3_DECOY"' 'echo 1' > "$t/ip3/cwd/notes.sh"; cp "$t/ip3/cwd/notes.sh" "$t/ip3/bin/notes.sh"; chmod +x "$t/ip3/bin/notes.sh"
printf 'id,text\n1,r1\n2,r2\n3,r3\n' > "$t/ip3.csv"; nfresh ip3s
(cd "$t/ip3/cwd" && PATH="$t/ip3/bin:$PATH" IP3_LOG="$t/ip3/log" IP3_REAL="$notes" IP3_DECOY="$t/ip3/decoy-ran" NOTES_FILE="$nf" sh "$t/ip3/imp/import.sh" "$t/ip3.csv") > "$t/out" 2> "$t/err" < /dev/null; rc=$?
xfail "import failed" 1 || fail "import P3: a failed second add prints only import failed, exit 1, nothing on stdout"
printf '%s\n' "2 add r1" "2 add r2" | cmp -s - "$t/ip3/log" && [ ! -e "$t/ip3/decoy-ran" ] ||
  fail "import P3: notes.sh next to import.sh gets exactly 2 calls, one argument per text and never the CSV on stdin, row 3 is never tried, and no notes.sh from PATH or the current dir runs"
nrun list; nok "1: r1" || fail "import P3: row 1, added before the failure, stays"
md4="$t/ip4/my dir"; mkdir -p "$md4" "$t/ip4/w" "$t/ip4/cdp/my dir" "$t/ip4/-d"
cp "$ish" "$notes" "$md4/"; cp "$ish" "$notes" "$t/ip4/-d/"
printf '%s\n' ': > "$IP4_DECOY"' 'echo 1' > "$t/ip4/cdp/my dir/notes.sh"
printf 'id,text\n1,p4\n' > "$t/ip4/ip4.csv"
ip4() {
  label=$1; shift; nfresh ip4s
  (cd "$t/ip4" && IP4_DECOY="$t/ip4/decoy-ran" NOTES_FILE="$nf" "$@") > "$t/out" 2> "$t/err" < /dev/null; rc=$?
  nok "imported 1" && [ ! -e "$t/ip4/decoy-ran" ] || fail "import P4: $label prints imported 1"
  nrun list; nok "1: p4" || fail "import P4: $label stores the note through the notes.sh next to import.sh"
}
ip4 "run by absolute path from another dir" sh -c 'cd w && sh "$1" "$2"' sh "$md4/import.sh" "$t/ip4/ip4.csv"
ip4 "run by a relative path through a dir with a space" sh "my dir/import.sh" ip4.csv
ip4 "run with CDPATH set to a dir that holds another my dir" env CDPATH="$t/ip4/cdp" sh "my dir/import.sh" ip4.csv
ip4 "run by a relative path through a dir named -d" sh -- -d/import.sh ip4.csv
ip4 "run from its own dir as sh import.sh" sh -c 'cd "my dir" && sh import.sh ../ip4.csv'
nfresh ip5; nrun add a; nrun add b; nrun add c; nrun del 3
printf 'id,text\n9,d\n' > "$t/ip5.csv"
irun "$t/ip5.csv"; nok "imported 1" || fail "import P5: a 1-row CSV after del 3 prints imported 1"
nrun list; nok "1: a" "2: b" "4: d" || fail "import P5: after add a, b, c and del 3 the imported note gets id 4, the deleted id is never reused"
nfresh ip6; printf '%s\n' 'id,text' '1,"x"' '2,""' 'abc,y' ',z' '"7",w' > "$t/ip6.csv"
irun "$t/ip6.csv"; nok "imported 4" || fail "import P6: 1,\"x\", 2,\"\", abc,y, ,z and \"7\",w print imported 4"
nrun list; nok "1: x" "2: y" "3: z" "4: w" || fail "import P6: a needlessly quoted field imports unquoted, a quoted empty field is skipped, and the id column is ignored whatever it holds"
[ "$had_root_notes" = yes ] || [ ! -e notes.txt ] || fail "notes P6: the import checks create no notes.txt in the repo root"
echo ok
