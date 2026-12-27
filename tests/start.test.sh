#!/bin/bash
# Tests of starting the session: the settings (SES-04), and the reasons (SES-08).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1
start() { run bash "$BOX/usr/bin/gamescope-session"; }
settings() { echo "$HOME/.config/steam-session/settings.conf"; }

# --- A normal start -------------------------------------------------------
computer
start
called=$(<"$HOME/called")
check "SES-04.1 opens on DP-2 at 4K and 120 Hz" has "$called" "-O DP-2 -W 3840 -H 2160 -r 120"
check "Steam runs with the options for Switch to Desktop" has "$called" "-- steam -steamdeck -steamos3"
check "the folder for Steam's own screen choice exists" test -d "$HOME/.config/gamescope"
check "a normal end is not an error" equal "$CODE" 0
check "SES-04.2 the settings file is made" test -f "$(settings)"
for name in SCREEN WIDTH HEIGHT REFRESH; do
    check "SES-04.2 $name is in it" grep -q "^$name=" "$(settings)"
done
check "SES-08.4 the log says where it is" has "$(newest_log)" "This log is $HOME/.local/state/steam-session/session-"
check "SES-08.6 only the owner can read the log" equal "$(stat -c %a "$HOME"/.local/state/steam-session/*.log)" 600
rm -rf "${BOX:?}"

# --- My own settings ------------------------------------------------------
computer
mkdir -p "$HOME/.config/steam-session"
printf '# mine\nSCREEN = HDMI-A-1\nWIDTH=2560\nHEIGHT=1600\nREFRESH=60' >"$(settings)"
cp "$(settings)" "$BOX/before"
start
check "SES-04.2 the settings are used" has "$(<"$HOME/called")" "-O HDMI-A-1 -W 2560 -H 1600 -r 60"
check "SES-04.3 a start leaves the file as it is" cmp "$BOX/before" "$(settings)"

# --- A screen that is not there -------------------------------------------
computer
screen card1-DP-2 disconnected
start
check "SES-04.4 unplugged, it starts on another screen" lacks "$(<"$HOME/called")" "-W 3840"
check "SES-04.4 and the log says so" has "$(newest_log)" "DP-2 is not plugged in"

# --- Settings that cannot be used -----------------------------------------
bad() { # bad <setting line> <what the message names>
    computer
    mkdir -p "$HOME/.config/steam-session"
    sed "s/^${1%%=*}=.*/$1/" "$REPO/usr/lib/steam-session/settings.default" >"$(settings)"
    cp "$(settings)" "$BOX/before"
    start
    check "SES-04.5 $1 is named" has "$OUT" "$2"
    check "SES-04.5 $1 does not start Gamescope" test ! -e "$HOME/called"
    check "SES-04.5 $1 leaves the file" cmp "$BOX/before" "$(settings)"
    check "SES-08.1 $1 brings the login screen back" equal "$CODE" 0
}
bad 'WIDTH=wide' 'WIDTH in the settings is "wide"'
bad 'REFRESH=0' 'REFRESH in the settings is "0"'
bad 'SCREEN=TV' 'SCREEN in the settings is "TV"'
bad 'SCREEN=DP-9' 'this computer has no such connector. It has: DP-2 HDMI-A-1'
bad 'HEIGHT=2161' 'has no size 3840x2161'
bad 'WIDTH=$(touch pwned)' 'WIDTH in the settings is'
check "a command in the settings is never run" test -z "$(find "$BOX" -name pwned)"
computer
mkdir -p "$HOME/.config/steam-session"
printf 'SCREEN=DP-2\nWIDTH=3840\nHEIGHT=2160\nREFRESH=120\nCOLOUR=red\n' >"$(settings)"
start
check "SES-04.5 a line it does not know is named" has "$OUT" "does not know: COLOUR=red"

computer
mkdir -p "$HOME/.config/steam-session"
printf 'SCREEN=DP-2\nWIDTH=\033[2Jfake\nHEIGHT=2160\nREFRESH=120\n' >"$(settings)"
start
check "SEC-003 codes in the settings do not reach the screen" lacks "$OUT" $'\033'
computer
mkdir -p "$HOME/.config/steam-session" && mkfifo "$(settings)"
run timeout 5 bash "$BOX/usr/bin/gamescope-session"
check "SEC-004 a pipe in place of the settings does not hang the start" has "$OUT" "cannot be read"
computer
mkdir -p "$HOME/.config/steam-session"
{ cat "$REPO/usr/lib/steam-session/settings.default"; head -c 3000000 /dev/zero | tr '\0' '#'; } >"$(settings)"
start
check "SEC-004 a huge settings file is read only at its start" has "$(<"$HOME/called")" "-O DP-2 -W 3840"

# --- What is missing ------------------------------------------------------
computer
stub ldd 'echo "	libdisplay-info.so.3 => not found"; echo "	libc.so.6 => /usr/lib/libc.so.6"'
start
check "SES-08.2 the driver's missing file is named" has "$OUT" "missing file: libdisplay-info.so.3."
check "SES-08.2 Gamescope is not started" test ! -e "$HOME/called"
check "SES-08.1 the message says where the log is" has "$OUT" "The full log is in $HOME/.local/state"
check "SES-08.4 the reason is in the log too" has "$(newest_log)" "libdisplay-info.so.3"
computer
rm "$BOX/usr/share/vulkan/icd.d/radeon_icd.json"
start
check "SES-08.2 no driver at all is named" has "$OUT" "sudo pacman -S vulkan-radeon"
computer
without gamescope
start
check "SES-08.3 a missing Gamescope is named" has "$OUT" "sudo pacman -S gamescope"
computer
without steam
start
check "SES-08.3 a missing Steam is named" has "$OUT" "sudo pacman -S steam"
computer
without mangoapp
start
check "SES-06.3 it starts without MangoHud" lacks "$(<"$HOME/called")" "--mangoapp"
check "SES-06.3 and the log says why" has "$(newest_log)" "sudo pacman -S mangohud"

# --- Crashes --------------------------------------------------------------
computer
stub gamescope 'echo "[gamescope] vulkan: vkCreateInstance failed (VkResult: -9)"; exit 134'
start
check "SES-08.1 a crash at the start is explained" has "$OUT" "no working graphics driver"
check "SES-08.1 a crash brings the login screen back" equal "$CODE" 0
computer
stub gamescope 'exit 1'
start
check "SES-08.1 so does a crash that ends with 1" equal "$CODE" 0
check "SES-08.1 the login manager never gets a 1" test -z "$(grep -nE 'exit ([1-9]|"?\$)' "$REPO/usr/bin/gamescope-session")"
computer
stub gamescope 'echo "[gamescope] launch: Primary child shut down!"; kill -PIPE $$'
start
check "closing Steam in the normal way shows no message" lacks "$OUT" "could not start"
computer
stub gamescope 'kill -PIPE $$'
start
check "a broken pipe for another reason does" has "$OUT" "stopped with code 141"
computer
sed -i 's/^SHORT=60/SHORT=1/' "$BOX/usr/bin/gamescope-session"
stub gamescope 'sleep 1.2; echo "Error: the game took everything down"; exit 139'
start
check "SES-08.5 a later crash is in the log" has "$(newest_log)" "Reason: Gamescope stopped with code 139"
check "SES-08.5 with its last error" has "$(newest_log)" "the game took everything down"
check "a later crash shows no message" equal "$OUT" ""
computer
stub gamescope 'kill -TERM $$'
start
check "shutting down shows no message" lacks "$OUT" "could not start"
computer
sed -i 's/^AT_ONCE=0$/AT_ONCE=5/' "$BOX/usr/bin/gamescope-session"
start
check "Steam closing at once is explained" has "$OUT" "Steam closed right after it started"

# --- The log --------------------------------------------------------------
computer
mkdir -p "$HOME/.local/state/steam-session"
for n in 1 2 3 4 5 6 7; do echo "old $n" >"$HOME/.local/state/steam-session/session-2026010$n-120000-1.log"; done
stub gamescope 'echo "user 76561198000000001 [U:1:39734273] password=hunter2 token: abc123 AccountName kent"; exit 1'
start
logs=("$HOME"/.local/state/steam-session/*.log)
check "SES-08.4 the last five logs are kept" equal "${#logs[@]}" 5
check "SES-08.4 the oldest go first" test ! -e "$HOME/.local/state/steam-session/session-20260103-120000-1.log"
log=$(newest_log)
for secret in 76561198000000001 39734273 hunter2 abc123 kent\"; do
    check "SES-08.6 the log leaves out $secret" lacks "$log\"" "$secret"
done
computer
stub gamescope 'sleep 20 & echo done'
SECONDS=0
start
check "a program left behind does not hold the session" test "$SECONDS" -lt 6

computer
stub gamescope 'printf "Authorization: Bearer abc.def-1 more-secret\nCookie: a=1; steamLoginSecure=7656%%7C%%7Cxyz\nsteamLoginSecure=lonely1\njwt eyJhbGciOi.eyJzdWIiOi.c2lnbmF0dXJl\nuserdata/39734273/config STEAM_0:1:19867136\nprogress 1\rprogress 2\nthe end\n"; exit 1'
start
log=$(newest_log)
for secret in abc.def-1 more-secret xyz lonely1 eyJzdWIiOi 39734273 19867136; do
    check "SEC-002 the log leaves out $secret" lacks "$log" "$secret"
done
check "what is no secret stays" has "$log" "the end"
check "PERF-003 a carriage return ends a line too" grep -q '^progress 2' <<<"$log"
computer
sed -i 's/^MOST_LOG=20000000$/MOST_LOG=2000/' "$BOX/usr/bin/gamescope-session"
stub gamescope 'head -c 9000 /dev/zero | tr "\0" x; echo; for n in {1..500}; do echo "line $n"; done; exit 1'
start
check "the log stops growing" has "$(newest_log)" "The log is full."
check "and stays near its limit" test "$(newest_log | wc -c)" -lt 6000
computer
stub gamescope 'exit 3'
start
check "ERR-006 a crash with no error line still says what to do" has "$OUT" "stopped with code 3. To find out more, run this on the desktop: steam-session-check"

# --- The message on the screen --------------------------------------------
computer
export STEAM_SESSION_READING_TIME=1
without gamescope
# Whether text shows was tried in a small virtual machine. Here, that it is asked for.
stub python3 'echo "$*" >"$HOME/asked-for-text"'
SECONDS=0
screen_text=$(env "PATH=$REAL_PATH" script -qec "env PATH='$PATH' bash '$BOX/usr/bin/gamescope-session'" /dev/null </dev/null 2>&1 | cat)
check "SES-08.1 the reason shows on the screen" has "$screen_text" "Gamescope is not installed"
check "SES-08.1 and tells how to go on" has "$screen_text" "Press any key"
check "SES-08.1 with no key, it ends by itself" test "$SECONDS" -le 4
check "SES-08.1 the screen is put in text mode first" grep -q '0x4B3A, 0' "$HOME/asked-for-text"
check "a command to run is on a line of its own" grep -q '^    *sudo pacman -S gamescope' <<<"$screen_text"

computer
mkdir -p "$HOME/.config/steam-session" && : >"$HOME/.config/steam-session/settings.conf"
run bash "$BOX/usr/bin/gamescope-session"
check "ERR-015 an empty settings file is made again" cmp "$BOX/usr/lib/steam-session/settings.default" "$HOME/.config/steam-session/settings.conf"
computer
stub steam :
export OFFER="from outside"
stub gamescope 'exit 1'
run bash "$BOX/usr/bin/gamescope-session"
unset OFFER
check "ERR-019 the message does not come from outside" lacks "$OUT" "from outside"
computer
rm "$BOX/usr/lib/steam-session/paths.sh"
run bash "$BOX/usr/bin/gamescope-session"
check "MOD-008 with a file of ours missing, it ends, and with 0" equal "$CODE" 0
check "MOD-008 and writes nothing in the home folder" test -z "$(ls -A "$HOME")"

finish
