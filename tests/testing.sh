# shellcheck shell=bash disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck disable=SC2034 # OUT and CODE are read by the tests.
# Shared by the tests: a throwaway computer in a folder, with stand-ins for the
# programs the scripts call. Nothing outside that folder is read or changed.
# Source it, call `computer`, then `run` a script and `check` what it did.

# Without a folder of their own, the tests would act on this computer. As root, the
# scripts take / for the computer to work on, whatever the tests say.
no_tests() { echo "No tests were run: $1" >&2; exit 1; }
((EUID != 0)) || no_tests "run them as yourself, not as root."
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) || no_tests "the repo cannot be read."
WORK=$(mktemp -d) && [[ -d $WORK ]] || no_tests "there is no temporary folder."
trap 'rm -rf -- "${WORK:?}"' EXIT
export HOME=$WORK
REAL_PATH=$PATH
PASSED=0 FAILED=0

# What systemd does with steam-session-login.service: `restart` ends the old one,
# clears, starts the new one, and answers once that says it is ready.
SERVICE='if [[ $* == "restart steam-session-login.service" ]]; then
            once=$STEAM_SESSION_ROOT/usr/lib/steam-session/login-once; box=$STEAM_SESSION_ROOT
            unset PKEXEC_UID
            if [[ -e $box/service ]]; then
                old=$(<"$box/service"); touch "$box/stopped-$old"; kill "$old" 2>/dev/null
                while kill -0 "$old" 2>/dev/null; do sleep 0.05; done
            fi
            bash "$once" clear; rm -f "$box/ready"
            (
                bash "$once" hold & echo $! >"$box/service"; wait $!
                [[ -e $box/stopped-$! ]] || bash "$once" clear
            ) >>"$box/service-said" 2>&1 &
            for _ in {1..40}; do [[ -e $box/ready ]] && exit 0; sleep 0.05; done; exit 1
        fi'

# A fresh computer: the repo's files in place, an AMD card, and two screens.
computer() {
    BOX=$(mktemp -d "${WORK:?}/box.XXXXXX") && [[ -d $BOX ]] || no_tests "there is no temporary folder."
    export HOME=$BOX/home/tester STEAM_SESSION_ROOT=$BOX XDG_RUNTIME_DIR=$BOX/run/user/1000
    unset PKEXEC_UID
    export STEAM_SESSION_READING_TIME=0.2
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$BOX/stubs" "$BOX/usr/share/vulkan/icd.d"
    cp -R "$REPO/usr" "$BOX/"
    [[ -d $REPO/etc ]] && cp -R "$REPO/etc" "$BOX/"
    PATH=$BOX/stubs:$REAL_PATH
    screen card1-DP-2 connected 3840x2160 2560x1440 1920x1080
    screen card1-HDMI-A-1 connected 2560x1600 3840x2160
    mkdir -p "$BOX/sys/class/drm/card1/device" && echo 0x1002 >"$BOX/sys/class/drm/card1/device/vendor"
    printf '{"ICD": {"library_path": "libvulkan_radeon.so", "api_version": "1.4"}}\n' >"$BOX/usr/share/vulkan/icd.d/radeon_icd.json"
    : >"$BOX/usr/lib/libvulkan_radeon.so"
    stub ldd 'echo "libc.so.6 => /usr/lib/libc.so.6"'
    stub steam 'echo "steam $*" >>"$HOME/called"'
    stub mangoapp :
    # Root's side of a switch: pkexec names the caller, and systemd records its orders.
    stub pkexec 'echo "pkexec $*" >>"$HOME/called"; [[ $1 == --* ]] && shift; PKEXEC_UID=$(id -u) exec "$@"'
    stub systemctl 'echo "systemctl $*" >>"$HOME/called"'"
        $SERVICE"
    stub systemd-notify 'echo ready >"$STEAM_SESSION_ROOT/ready"'
    stub pgrep 'exit 1'
    stub pkill 'exit 1'
    LOGIN=$BOX/run/steam-session/login.conf LINK=$BOX/etc/plasmalogin.conf.d/zz-steam-session.conf
    mkdir -p "${LOGIN%/*}" "${LINK%/*}" "$BOX/sessions" && : >"$LOGIN"
    ln -s /run/steam-session/login.conf "$LINK"
    # The service holds a login for a moment here, not for a minute.
    sed -i 's/^WAIT=60$/WAIT=2/' "$BOX/usr/lib/steam-session/login-once"
    session 2 "$(id -u)" user seat0
    stub loginctl 'cd "$STEAM_SESSION_ROOT/sessions" || exit 1
        if [[ $1 == list-sessions ]]; then for s in *; do echo "$s 1000 tester seat0 1 user tty1 no -"; done
        else cat "$2"; fi'
    touch "$BOX/usr/share/wayland-sessions/plasma.desktop"
    # Records its arguments, and ends at once, which these tests let pass.
    sed -i 's/^AT_ONCE=5$/AT_ONCE=0/' "$BOX/usr/bin/gamescope-session"
    stub gamescope 'echo "gamescope $*" >>"$HOME/called"; env >"$HOME/environment"'
}

screen() { # screen <card-connector> <connected|disconnected> <sizes...>
    local folder=$BOX/sys/class/drm/$1
    mkdir -p "$folder" && echo "$2" >"$folder/status" && shift 2
    printf '%s\n' "$@" >"$folder/modes"
}

session() { # session <id> <uid> <class> <seat>: someone logged in
    printf 'User=%s\nSeat=%s\nClass=%s\n' "$2" "$4" "$3" >"$BOX/sessions/$1"
}

stub() { # stub <name> <body>: a stand-in program
    printf '#!/bin/bash\n%s\n' "$2" >"$BOX/stubs/$1" && chmod +x "$BOX/stubs/$1"
}

# Hides a program that this computer may have, by a PATH with only what the scripts need.
without() { # without <name...>
    local tool
    mkdir -p "$BOX/tools"
    for tool in bash awk gawk sed grep sort tr head tail cut fold cat date mkdir mktemp rm cp mv ls chmod sleep id stat env touch find install dirname basename sha256sum uniq cmp readlink; do
        ln -sf "$(PATH=$REAL_PATH command -v "$tool")" "$BOX/tools/$tool"
    done
    for tool in "$@"; do rm -f "$BOX/stubs/$tool" "$BOX/tools/$tool"; done
    PATH=$BOX/stubs:$BOX/tools
}

run() { # run <command...>: its output in OUT, its code in CODE
    OUT=$("$@" 2>&1 </dev/null)
    CODE=$?
    # The message is wrapped to the screen, so the tests read it as one line.
    OUT=$(tr -s '\n ' '  ' <<<"$OUT" | tr -s ' ')
    OUT=${OUT% }
}

newest_log() { cat "$(find "$HOME/.local/state/steam-session" -name '*.log' | sort | tail -n 1)"; }

check() { # check <acceptance line and what> <command...>
    local what=$1
    shift
    if "$@" >/dev/null 2>&1; then
        PASSED=$((PASSED + 1))
    else
        FAILED=$((FAILED + 1))
        printf 'FAIL %s\n     %s\n' "$what" "$*"
    fi
}

has() { [[ $1 == *"$2"* ]]; }     # has <text> <part>
lacks() { [[ $1 != *"$2"* ]]; }   # lacks <text> <part>
equal() { [[ $1 == "$2" ]]; }     # equal <a> <b>

finish() {
    printf '%s: %s passed, %s failed\n' "$(basename "$0")" "$PASSED" "$FAILED"
    ((FAILED == 0))
}
