#!/bin/bash
# Tests of going back to the Gamescope that worked before a bad update (SES-13).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1
start() { run bash "$BOX/usr/bin/gamescope-session"; }

# Starts on a text screen, presses a key once the message shows, and gives what showed.
press() { # press <key>
    SHOWN=$( (sleep 1.2; printf '%s' "$1"; sleep 1) | env "PATH=$REAL_PATH" script -qec "env PATH='$PATH' STEAM_SESSION_READING_TIME=4 bash '$BOX/usr/bin/gamescope-session'" /dev/null 2>&1 | tr -s '\r\n ' ' ')
}

# A computer whose Gamescope has the given version, and ran well for "a minute".
ready() {
    computer
    sed -i 's/^SHORT=60/SHORT=1/' "$BOX/usr/bin/gamescope-session"
    OLD=$HOME/.local/state/steam-session/gamescope.before
    mv "$BOX/stubs/gamescope" "$BOX/usr/bin/gamescope"
    PATH=$BOX/stubs:$BOX/usr/bin:$REAL_PATH
    stub python3 :
    version one 'sleep 1.1'
    start
}
version() { # version <name> <what it does>: an update of Arch's Gamescope
    printf '#!/bin/bash\n# version %s\necho "%s ran" >>"$HOME/called"\n%s\n' "$1" "$1" "$2" >"$BOX/usr/bin/gamescope"
}
ran() { grep ' ran$' "$HOME/called" | tr '\n' ' '; }

ready
check "SES-13.1 one that ran well is kept" cmp "$BOX/usr/bin/gamescope" "$OLD"
version two 'exit 134'
start
check "SES-13.1 one that crashed is not kept" grep -q 'version one' "$OLD"
check "nothing half kept is left" test ! -e "$OLD.steam-session-new"
check "SES-13.2 the message offers the old one" has "$OUT" "Press G to go back to the Gamescope that worked before."
rm "$HOME/called"
press x
check "SES-13.2 another key does not start it" equal "$(ran)" "two ran "
press g
check "SES-13.2 the offer is on the screen" has "$SHOWN" "Press G to go back"
check "SES-13.2 G starts the old one at once" equal "$(ran)" "two ran two ran one ran "
start
check "SES-13.3 the old one stays in use" equal "$(ran)" "two ran two ran one ran one ran "
check "SES-13.3 the log says so" has "$(newest_log)" "Using the Gamescope from before"
run bash "$BOX/usr/bin/steam-session-check"
check "SES-13.3 the check says so" has "$OUT" "uses the Gamescope from before"
check "SES-13.5 Arch's own is not changed" grep -q 'version two' "$BOX/usr/bin/gamescope"
version three 'sleep 1.1'
start
check "SES-13.3 an update of Arch's ends that" equal "$(ran)" "two ran two ran one ran one ran three ran "
check "SES-13.1 and that one is kept once it ran well" grep -q 'version three' "$OLD"
run bash "$BOX/usr/bin/steam-session-check"
check "the check has nothing more to say" lacks "$OUT" "from before"

ready
version two 'exit 134'
printf '#!/bin/bash\n# version one, with a missing library\nexit 127\n' >"$OLD"
press g
check "SES-13.4 when the old one fails too, it says that" has "$SHOWN" "It could not start either"
check "SES-13.4 the login screen comes back" test ! -e "$HOME/.local/state/steam-session/use-gamescope-before"

ready
version one 'exit 134'
cp "$BOX/usr/bin/gamescope" "$OLD"
start
check "with no other version, nothing is offered" lacks "$OUT" "Press G"

# A shutdown ends the session with a signal, and nothing after Gamescope runs.
ready
version two 'sleep 1.6; kill -KILL $PPID; sleep 0.2'
start
check "ERR-009 a shutdown from Steam keeps the one that ran well" grep -q 'version two' "$OLD"
ready
version two 'exit 134'
stub cp 'for to; do :; done; echo half >"$to"; echo "cp: no space left" >&2; exit 1'
start
check "ERR-010 a copy that fails is not left behind" test ! -e "$OLD.steam-session-new"
check "ERR-010 and the log says why" has "$(newest_log)" "could not be kept for a bad update: cp: no space left"
# The next computer gets a cp that works.
PATH=$REAL_PATH
ready
mkdir "$BOX/own" && PATH=$BOX/own:$PATH
printf '#!/bin/bash\nexit 134\n' >"$BOX/own/gamescope" && chmod +x "$BOX/own/gamescope"
press g
start
check "MOD-006 with another in PATH, going back works" equal "$(ran)" "one ran one ran one ran "
version four 'sleep 0.1'
start
check "MOD-006 and an update of Arch's ends it" equal "$(ran)" "one ran one ran one ran "
computer
stub gamescope 'exit 134'
start
check "with none kept yet, nothing is offered" lacks "$OUT" "Press G"

finish
