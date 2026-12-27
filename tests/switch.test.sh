#!/bin/bash
# Tests of switching between Steam and Plasma (SES-02, SES-03), and of the password
# at the login screen that comes back after it (SES-01, SES-02).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1
# Runs login-once as pkexec does, for CALLER, or for me.
once() { run env PKEXEC_UID="${CALLER-$me}" bash "$BOX/usr/lib/steam-session/login-once" "$@"; }
me=$(id -u) name=$(id -un)

# --- Steam to Plasma ------------------------------------------------------
computer
stub gamescope 'bash "$STEAM_SESSION_ROOT/usr/bin/steamos-session-select" plasma'
run bash "$BOX/usr/bin/gamescope-session"
check "MOD-010 login-once names the same files as paths.sh" grep -qF "$(bash -c '. "$1"; echo "LINK=\$ROOT/$LOGIN_LINK"' - "$REPO/usr/lib/steam-session/paths.sh")" "$REPO/usr/lib/steam-session/login-once"
check "SES-02.1 Switch to Desktop closes Steam" grep -q '^steam -shutdown' "$HOME/called"
check "SES-02.1 the next login is Plasma, for me" equal "$(<"$LOGIN")" "[Autologin]
User=$name
Session=plasma.desktop
Relogin=true"
check "SES-02.2 clearing it is under way" grep -q '^systemctl restart steam-session-login.service' "$HOME/called"
check "SES-02.1 the note is used up" test ! -e "$XDG_RUNTIME_DIR/steam-session-next"
check "a switch shows no message" equal "$OUT" ""
check "a switch is not an error" equal "$CODE" 0

computer
run env XDG_RUNTIME_DIR="$BOX/not-there" bash "$BOX/usr/bin/steamos-session-select" plasma
check "ERR-014 with no place for the note, Steam stays open" test "$CODE" = 1 -a ! -e "$HOME/called"
computer
stub gamescope 'bash "$STEAM_SESSION_ROOT/usr/bin/steamos-session-select"; exit 139'
run bash "$BOX/usr/bin/gamescope-session"
check "SES-02.1 a crash while closing still switches" has "$(<"$LOGIN")" "Session=plasma.desktop"

computer
stub gamescope 'bash "$STEAM_SESSION_ROOT/usr/bin/steamos-session-select" plasma'
stub pgrep 'n=$(cat "$HOME/n" 2>/dev/null); echo $((n + 1)) >"$HOME/n"; ((n < 3))'
stub pkexec 'echo "after $(cat "$HOME/n") looks" >>"$HOME/called"; exit 1'
run bash "$BOX/usr/bin/gamescope-session"
check "SES-02.4 it waits until Steam has closed" grep -q 'after 4 looks' "$HOME/called"
check "SES-02.3 a refused switch leaves the password on" equal "$(<"$LOGIN")" ""
check "SES-02.3 and the log says so" has "$(newest_log)" "The login screen will ask for a password"

computer
sed -i 's/^CLOSING=75$/CLOSING=3/' "$BOX/usr/bin/gamescope-session"
stub gamescope 'bash "$STEAM_SESSION_ROOT/usr/bin/steamos-session-select"'
stub pgrep 'exit 0'
stub pkill 'echo "pkill $*" >>"$HOME/called"'
run bash "$BOX/usr/bin/gamescope-session"
check "SES-02.4 Steam that does not close is told to" grep -q "^pkill -u $me -x steam" "$HOME/called"
check "SES-02.1 and the switch goes on" has "$(<"$LOGIN")" "Session=plasma.desktop"
computer
stub gamescope 'sleep 6 & bash "$STEAM_SESSION_ROOT/usr/bin/steamos-session-select"'
begin=$(date +%s%N)
run bash "$BOX/usr/bin/gamescope-session"
took=$((($(date +%s%N) - begin) / 1000000))
check "a program left behind does not slow the switch, $took ms" test "$took" -lt 1500

computer
run bash "$BOX/usr/bin/gamescope-session"
check "SES-02.2 ending without a switch allows no login" equal "$(<"$LOGIN")" ""
echo plasma >"$XDG_RUNTIME_DIR/steam-session-next"
run bash "$BOX/usr/bin/gamescope-session"
check "SES-02.2 an old note does not switch" equal "$(<"$LOGIN")" ""

# --- The password comes back ----------------------------------------------
gone() { # gone: the login is taken back within a few seconds
    for _ in {1..50}; do [[ -s $LOGIN ]] || return 0; sleep 0.1; done
    return 1
}
computer
once allow plasma
check "SES-02.1 it answers once the login is allowed" test -s "$LOGIN"
check "SES-02.1 the login manager is led to it" equal "$(readlink "$LINK")" /run/steam-session/login.conf
session 7 0 user seat0
session 8 "$me" user ''
session 9 "$me" greeter seat0
sleep 0.8
check "another person's login, or one over the network, does not use it" test -s "$LOGIN"
SECONDS=0
session 10 "$me" user seat0
check "SES-02.2 once I am in, the password is back" gone
check "SES-02.2 at once, not at the end of the wait" test "$SECONDS" -le 1
computer
once allow plasma
check "SES-02.3 unused, it is taken back" gone
check "SES-02.2 it waits a minute at most" grep -q '^WAIT=60$' "$REPO/usr/lib/steam-session/login-once"

# SEC-001: nothing a caller does makes the login outlast the service.
computer
once allow plasma
once allow steam
check "a second switch takes the place of the first" has "$(<"$LOGIN")" "Session=steam.desktop"
check "and is taken back too" gone
computer
stub systemctl 'touch "$HOME/asked"; sleep 30'
PKEXEC_UID=$me bash "$BOX/usr/lib/steam-session/login-once" allow plasma >/dev/null 2>&1 &
paused=$!
while [[ ! -e $HOME/asked ]]; do sleep 0.05; done
kill -STOP "$paused"
pkill_real() { PATH=$REAL_PATH pkill "$@"; }
pkill_real -P "$paused"
kill -CONT "$paused"
wait "$paused" 2>/dev/null
check "a caller that was paused writes no login of its own" test ! -s "$LOGIN"
computer
stub systemctl 'stat -c %a "$STEAM_SESSION_ROOT/run/steam-session/request" >"$HOME/mode"; exit 1'
echo "1 plasma" >"$BOX/run/steam-session/request" && chmod 666 "$BOX/run/steam-session/request"
(umask 0 && once allow plasma)
check "SEC-008 only root can change who the login is for" equal "$(<"$HOME/mode")" 600
unit=$(<"$REPO/usr/lib/systemd/system/steam-session-login.service")
check "SES-02.2 systemd clears it however the service ends" has "$unit" "ExecStopPost=/usr/lib/steam-session/login-once clear"
check "SEC-010 systemd ends it, should it hang" has "$unit" "RuntimeMaxSec=62"
check "the caller hears back only once it is ready" has "$unit" "Type=notify"

computer
echo '[Autologin]' >"$LOGIN"
bash "$BOX/usr/lib/steam-session/login-once" clear
check "SES-01.1 a start of the login manager takes it back" test ! -s "$LOGIN"
check "SES-01.1 it does so before it starts" grep -q '^ExecStartPre=-/usr/lib/steam-session/login-once clear' "$REPO/usr/lib/systemd/system/plasmalogin.service.d/steam-session.conf"
rm -r "${BOX:?}/run/steam-session"
bash "$BOX/usr/lib/steam-session/login-once" clear
check "SES-01.1 after a restart it makes the empty file" test -f "$LOGIN"

# --- Who and what is allowed ----------------------------------------------
refused() { # refused <what> <words> <caller>
    computer
    # The words are separate arguments, as pkexec passes them.
    # shellcheck disable=SC2086
    CALLER=$3 once $2
    check "$1 is refused" test "$CODE" -ne 0
    check "$1 allows nothing" equal "$(<"$LOGIN")" ""
}
refused "another session" "allow ../../../tmp/evil" "$me"
refused "no session" allow "$me"
refused "root" "allow plasma" 0
refused "a system account" "allow plasma" 81
refused "no caller" "allow plasma" ""
refused "a made-up caller" "allow plasma" "1000 User=root"
refused "a caller who does not exist" "allow plasma" 59999
refused "holding, by a caller" hold "$me"
refused "clearing, by a caller" clear "$me"
computer
echo "0 plasma" >"$BOX/run/steam-session/request"
bash "$BOX/usr/lib/steam-session/login-once" hold 2>/dev/null
check "the service checks the person again" equal "$(<"$LOGIN")" ""
computer
stub systemctl 'exit 1'
once allow plasma
check "SES-02.2 with no service to clear it, it is not allowed" equal "$(<"$LOGIN")" ""
check "and it says so" has "$OUT" "could not be allowed"
computer
rm "$LINK"
once allow plasma
check "before the first restart, it says to restart" has "$OUT" "Restart the computer once"
policy=$(<"$REPO/usr/share/polkit-1/actions/io.github.ordinarylinuxuser.steam-session.policy")
check "only the person at the computer may switch" has "$policy" "<allow_any>no</allow_any>"
check "and not from another session" has "$policy" "<allow_inactive>no</allow_inactive>"

# --- Plasma to Steam ------------------------------------------------------
# Plasma's logout service: `busctl call` starts it, and `status` works while it runs.
plasma() { # plasma <what happens while it logs out>
    stub busctl 'if [[ $2 == call ]]; then
            echo "$*" >>"$HOME/called"; touch "$HOME/busy"
            { sleep 0.7; '"$1"'; rm "$HOME/busy"; } >/dev/null 2>&1 &
        else [[ -e $HOME/busy ]]; fi'
}
end_script='bash "$STEAM_SESSION_ROOT/etc/xdg/plasma-workspace/shutdown/steam-session-return.sh"'
computer
plasma "$end_script"
run bash "$BOX/usr/bin/steam-session-return"
check "SES-03.1 the icon asks Plasma to log out" grep -q 'org.kde.Shutdown logout' "$HOME/called"
check "SES-03.1 the next login is Steam" has "$(<"$LOGIN")" "Session=steam.desktop"
computer
plasma :
run bash "$BOX/usr/bin/steam-session-return"
check "SES-03.3 a cancelled logout allows nothing" equal "$(<"$LOGIN")" ""
check "SES-03.3 and leaves no note" test ! -e "$XDG_RUNTIME_DIR/steam-session-next"
run bash "$BOX/etc/xdg/plasma-workspace/shutdown/steam-session-return.sh"
check "SES-03.3 so a normal logout later asks for a password" equal "$(<"$LOGIN")" ""
computer
sed -i 's/^PATIENCE=600$/PATIENCE=1/' "$BOX/usr/bin/steam-session-return"
stub busctl 'exit 0'
stub kdialog 'echo "$*" >"$HOME/window"'
run bash "$BOX/usr/bin/steam-session-return"
check "PERF-005 a logout that hangs ends the wait, and a window says so" has "$(cat "$HOME/window")" "did not finish logging out"
check "PERF-005 and leaves no note" test ! -e "$XDG_RUNTIME_DIR/steam-session-next"
computer
stub busctl 'exit 1'
stub kdialog 'echo "$*" >"$HOME/window"'
run bash "$BOX/usr/bin/steam-session-return"
check "outside Plasma, a window says why" has "$(<"$HOME/window")" "works only in Plasma"
computer
rm -r "${BOX:?}/run/steam-session"
stub kdialog 'echo "$*" >"$HOME/window"'
stub busctl 'touch "$HOME/logged-out"'
run bash "$BOX/usr/bin/steam-session-return"
check "before the first restart, a window says to restart" has "$(<"$HOME/window")" "Restart the computer once"
check "and I am not logged out" test ! -e "$HOME/logged-out"
computer
stub pkexec 'echo "not authorized" >&2; exit 127'
plasma "$end_script"
run bash "$BOX/usr/bin/steam-session-return"
check "a refused switch leaves its reason for the check" has "$(cat "$HOME/.local/state/steam-session/last-switch-failed")" "not authorized"
check "SES-01.3 the README names the session as the login screen does" grep -q "$(sed -n 's/^Name=//p' "$REPO/usr/share/wayland-sessions/steam.desktop")" "$REPO/README.md"

finish
