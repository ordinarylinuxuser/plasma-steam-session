#!/bin/bash
# Tests of the session's own copy of Gamescope, which may run at a higher priority
# than the game (SES-05.5, D-SES-012).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1
FAST=usr/lib/steam-session/gamescope

# An installed Gamescope, which is also the one in PATH, and a setcap that works.
ready() {
    computer
    mv "$BOX/stubs/gamescope" "$BOX/usr/bin/gamescope"
    sed -i 's/echo "gamescope /echo "$0 /' "$BOX/usr/bin/gamescope"
    PATH=$BOX/stubs:$BOX/usr/bin:$REAL_PATH
    stub setcap 'echo "setcap $*" >>"$HOME/called"'
}
make() { run bash "$BOX/usr/lib/steam-session/fast-gamescope"; }

ready
make
check "SES-05.5 there is a copy" cmp "$BOX/usr/bin/gamescope" "$BOX/$FAST"
check "SES-05.5 it has the permission before it is in place" grep -q "^setcap cap_sys_nice=eip $BOX/$FAST.steam-session-new" "$HOME/called"
check "Arch's own Gamescope is left alone" lacks "$(<"$HOME/called")" "/usr/bin/gamescope"
run bash "$BOX/usr/bin/gamescope-session"
check "SES-05.5 the session runs the copy" grep -q "^$BOX/$FAST -e" "$HOME/called"

echo '# a newer version' >>"$BOX/usr/bin/gamescope"
run bash "$BOX/usr/bin/gamescope-session"
check "an old copy is not used after an update" grep -q "^$BOX/usr/bin/gamescope -e" "$HOME/called"
check "and the log says why" has "$(newest_log)" "normal priority"
make
check "SES-05.5 pacman's hook renews it" cmp "$BOX/usr/bin/gamescope" "$BOX/$FAST"
hook=$(<"$REPO/etc/pacman.d/hooks/steam-session-gamescope.hook")
for part in "Operation = Upgrade" "Target = gamescope" "When = PostTransaction" "Exec = /usr/lib/steam-session/fast-gamescope"; do
    check "SES-05.5 the hook has: $part" has "$hook" "$part"
done

stub setcap 'exit 1'
make
check "with no permission given, there is no copy" test ! -e "$BOX/$FAST" -a ! -e "$BOX/$FAST.steam-session-new"
check "and it says so" has "$OUT" "normal priority: the permission could not be given"
run bash "$BOX/usr/bin/gamescope-session"
check "the session still starts" equal "$CODE" 0
ready
mkdir "$BOX/own" && printf '#!/bin/bash\n# my own build\n' >"$BOX/own/gamescope" && chmod +x "$BOX/own/gamescope"
PATH=$BOX/own:$PATH
make
run bash "$BOX/usr/bin/gamescope-session"
check "ERR-007 another Gamescope in PATH does not turn the copy off" grep -q "^$BOX/$FAST -e" "$HOME/called"
ready
stub setcap 'kill -TERM $PPID; sleep 0.2'
make
check "ERR-008 interrupted, it leaves nothing behind" test -z "$(find "$BOX/usr/lib/steam-session" -name 'gamescope*')"
ready
make
rm "$BOX/usr/bin/gamescope"
make
check "when Gamescope is removed, the copy goes too" test ! -e "$BOX/$FAST"
check "which does not fail pacman" equal "$CODE" 0

finish
