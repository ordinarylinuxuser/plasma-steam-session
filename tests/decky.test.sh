#!/bin/bash
# Tests of naming the program that keeps Decky Loader from Steam (SES-12).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1

# A computer with Decky Loader, and what listens on each port, as ss prints it.
decky() { # decky <line for 8080> <line for 1337>
    computer
    mkdir -p "$HOME/homebrew/services" && touch "$HOME/homebrew/services/PluginLoader"
    printf '%s\n' "$1" >"$HOME/8080"
    printf '%s\n' "$2" >"$HOME/1337"
    stub ss 'port="$*"; cat "$HOME/${port##*:}"'
    stub docker 'exit 1'
    stub curl 'exit 7'
    stub systemctl '[[ $1 == is-active ]]'
}
verify() {
    run bash "$BOX/usr/bin/steam-session-check"
    # Only what it says about Decky: the rest is not set up here.
    ABOUT=$(grep -oE '(OK|WRONG) +Decky Loader.*' <<<"$OUT" | sed 's/ NOTE .*//')
}
line() { echo "LISTEN 0 4096 $1 0.0.0.0:* $2"; }
STEAM=$(line 127.0.0.1:8080 'users:(("steamwebhelper",pid=9,fd=60))')
DECKY=$(line 127.0.0.1:1337)

decky "$(line 127.0.0.1:8080)" "$DECKY"
stub docker 'echo "other-1 0.0.0.0:80->80/tcp"; echo "odysseus-searxng-1 127.0.0.1:8080->8080/tcp"'
verify
check "SES-12.1 a container on Steam's port is named" has "$ABOUT" "the container odysseus-searxng-1 uses port 8080, which Steam needs. Give it another port"
check "SES-12.1 it counts as wrong" equal "$CODE" 1
decky "$(line 127.0.0.1:8080)" "$DECKY"
stub docker 'exec sleep 20'
SECONDS=0
verify
check "PERF-004 a Docker that hangs does not hold the check" test "$SECONDS" -lt 8 -a -n "$ABOUT"
decky "$(line '*:8080' 'users:(("syncthing",pid=9,fd=6))')" "$DECKY"
verify
check "SES-12.1 a program on Steam's port is named" has "$ABOUT" "syncthing uses port 8080"
decky "$STEAM" "$(line 0.0.0.0:1337 'users:(("node",pid=9,fd=6))')"
verify
check "SES-12.1 a program on Decky's port is named" has "$ABOUT" "node uses port 1337, which Decky Loader needs"
decky "$STEAM
$(line '[::1]:8080' 'users:(("python3",pid=9,fd=6))')" "$DECKY"
verify
check "SES-12.1 it is found next to Steam too" has "$ABOUT" "python3 uses port 8080"
decky "$(line 127.0.0.1:8080)" "$DECKY"
verify
check "SES-12.2 with no name, it says how to see it" has "$ABOUT" "sudo ss -ltnp 'sport = :8080'"
decky "$STEAM" "$DECKY"
stub ss "exit 1"
verify
check "ERR-013 a port that cannot be seen is not called fine" has "$ABOUT" "What uses port 8080 cannot be seen"
decky "$STEAM" "$DECKY"
stub systemctl 'exit 3'
verify
check "SES-12.2 so does a stranger on Decky's port" has "$ABOUT" "sudo ss -ltnp 'sport = :1337'"

decky "$STEAM" "$DECKY"
verify
check "SES-12.3 Steam and Decky on their own ports are fine" equal "$ABOUT" "OK Decky Loader"
decky "$(line 127.0.0.1:8080)" "$DECKY"
stub curl 'echo "{\"webSocketDebuggerUrl\": \"ws://127.0.0.1:8080/x\"}"'
verify
check "SES-12.3 Steam that ss cannot name is asked" has "$ABOUT" "OK Decky Loader"
decky "" ""
verify
check "SES-12.3 with nothing running, all is well" has "$ABOUT" "OK Decky Loader"
decky "$(line '*:8080' 'users:(("syncthing",pid=9,fd=6))')" ""
rm -r "${HOME:?}/homebrew"
verify
check "SES-12.4 without Decky, it says nothing" equal "$ABOUT" ""

finish
