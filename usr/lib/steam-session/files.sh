#!/bin/bash
# What installer.sh and uninstaller.sh share: whose computer it is, and which files
# are ours. Sourced, not run.
#
# Every removal names its target with ${...:?}, so an empty name stops the script
# and never turns into a removal of / or a folder of the system.

# Never empty, for the same reason.
ROOT=/
if ((EUID != 0)); then
    # The tests run them as a normal user, against a folder in place of /.
    ROOT=${STEAM_SESSION_ROOT:-}
    if [[ -z $ROOT ]]; then
        echo "Run it with: sudo $0" >&2
        exit 1
    fi
fi
STATE=${ROOT%/}/var/lib/steam-session
# Each file we installed, with its checksum.
LIST=$STATE/installed
# Read by the scripts that source this file.
# shellcheck disable=SC2034
ICON=usr/share/applications/steam-session-return.desktop
# The session's own copy of Gamescope, which fast-gamescope makes.
# shellcheck disable=SC2034
COPY=usr/lib/steam-session/gamescope
# The login manager reads the one allowed login through this link. What it points to
# is in memory, so a login never outlasts a restart.
# shellcheck disable=SC2034
LINK=etc/plasmalogin.conf.d/zz-steam-session.conf
# shellcheck disable=SC2034
LINK_TO=/run/steam-session/login.conf

# Whether a line of the list is a place we install to. Nothing else is ever touched.
is_our_place() { [[ $1 =~ ^(usr|etc)/[A-Za-z0-9/._-]+$ && $1 != *..* && $1 != */ ]]; }

# Removes one file, or one empty folder, at a place of ours.
remove_file() { is_our_place "$1" && rm -f -- "${ROOT:?}/${1:?}"; }
remove_folder() { is_our_place "$1" && rmdir -- "${ROOT:?}/${1:?}" 2>/dev/null; }

# The person who ran sudo. Their settings, logs, and desktop are the ones to use.
find_owner() {
    if ((EUID != 0)); then
        OWNER=$(id -un) OWNER_HOME=$HOME
        return
    fi
    OWNER=${SUDO_USER:-}
    if [[ -z $OWNER || $OWNER == root ]]; then
        echo "Run it from your own account, with: sudo $0" >&2
        exit 1
    fi
    OWNER_HOME=$(getent passwd "$OWNER" | cut -d: -f6)
    [[ $OWNER_HOME == /?* && -d $OWNER_HOME ]] || { echo "$OWNER has no home folder." >&2; exit 1; }
}

# Runs a command as the owner, so root never writes into their home folder.
as_owner() {
    if ((EUID != 0)); then
        "$@"
    else
        runuser -u "$OWNER" -- env -C "$OWNER_HOME" HOME="$OWNER_HOME" XDG_RUNTIME_DIR="/run/user/$(id -u "$OWNER")" "$@"
    fi
}

checksum() { sha256sum -- "$1" | cut -d' ' -f1; }
is_ours() { grep -qE "^[0-9a-f]{64}  $1\$" "$LIST" 2>/dev/null; }
is_unchanged() { [[ -f $ROOT/$1 ]] && grep -q "^$(checksum "$ROOT/$1")  $1\$" "$LIST"; }

# Whether a file comes from the scripts this repo had before: at one of their
# places, and not from a package.
is_from_before() {
    case $1 in
        usr/bin/gamescope-session | usr/bin/jupiter-biosupdate | usr/bin/steamos-select-branch | \
            usr/bin/steamos-session-select | usr/bin/steamos-update | usr/bin/steamos-polkit-helpers/* | \
            usr/share/wayland-sessions/steam.desktop) ! pacman -Qo "/$1" >/dev/null 2>&1 ;;
        *) return 1 ;;
    esac
}

# Copies a file aside. The uninstaller leaves these, and says where they are.
keep() { mkdir -p "$STATE/kept/${1%/*}" && cp -a -- "$ROOT/$1" "$STATE/kept/$1"; }
