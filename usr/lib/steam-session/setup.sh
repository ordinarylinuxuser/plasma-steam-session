# shellcheck shell=bash
# The settings and the checks that gamescope-session, steam-session-check, and
# update-notice share.
# Sourced, not run. Each check adds what is wrong, and what to do, to PROBLEMS.
#
# It turns on extglob and nullglob for whoever sources it: a pattern that matches
# no file gives nothing, which the scripts count on too.

shopt -s extglob nullglob
# shellcheck source=usr/lib/steam-session/paths.sh
. "${BASH_SOURCE[0]%/*}/paths.sh" || return 1

# A folder in place of /, for the tests only.
ROOT=${STEAM_SESSION_ROOT:-}
SETTINGS_FILE=$HOME/.config/steam-session/settings.conf
# Read by the scripts that source this file.
# shellcheck disable=SC2034
LOG_DIR=$HOME/$LOG_FOLDER
OLD_GAMESCOPE=$HOME/$OLD_GAMESCOPE USE_OLD=$HOME/$USE_OLD

PROBLEMS=()
SCREEN='' WIDTH='' HEIGHT='' REFRESH=''
# "yes" once check_screen has found the chosen screen plugged in.
SCREEN_CONNECTED=no

# Text from the settings or a log can hold codes that move the cursor or hide text.
plain() { printf '%s' "${1//[[:cntrl:]]/}"; }

problem() { PROBLEMS+=("$(plain "$1")"); }

# Whether there are no settings yet, or only a file that a full disk left empty.
has_no_settings() { [[ ! -e $SETTINGS_FILE || (-f $SETTINGS_FILE && ! -s $SETTINGS_FILE) ]]; }

# Makes the settings file from the default one, when there is none yet.
make_settings() {
    has_no_settings || return
    # Beside it, then moved, so that there is never half a file.
    mkdir -p "${SETTINGS_FILE%/*}" && cp "$ROOT/usr/lib/steam-session/settings.default" "$SETTINGS_FILE.$UNFINISHED" &&
        mv -fT -- "$SETTINGS_FILE.$UNFINISHED" "$SETTINGS_FILE"
}

# Reads the settings as values. The file is never run as code.
read_settings() {
    local line key value
    if [[ ! -f $SETTINGS_FILE || ! -r $SETTINGS_FILE ]]; then
        problem "The settings file $SETTINGS_FILE cannot be read."
        return
    fi
    while IFS= read -r line || [[ -n $line ]]; do
        [[ $line =~ ^[[:space:]]*(#|$) ]] && continue
        key=${line%%=*} value=${line#*=}
        key=${key//[[:space:]]/} value=${value//[[:space:]]/}
        case $key in
            SCREEN) SCREEN=$value ;;
            WIDTH) WIDTH=$value ;;
            HEIGHT) HEIGHT=$value ;;
            REFRESH) REFRESH=$value ;;
            *) problem "The settings file has a line the session does not know: ${line:0:60}" ;;
        esac
    done < <(head -c 16384 -- "$SETTINGS_FILE")
    [[ $SCREEN =~ ^[A-Za-z]+(-[A-Za-z]+)?-[0-9]+$ ]] ||
        problem "SCREEN in the settings is \"${SCREEN:0:40}\". It should be a connector, such as DP-2."
    check_number WIDTH "$WIDTH" 640 15360
    check_number HEIGHT "$HEIGHT" 480 8640
    check_number REFRESH "$REFRESH" 24 1000
}

check_number() { # check_number <setting> <value> <least> <most>
    if [[ ! $2 =~ ^[1-9][0-9]{0,4}$ ]] || (($2 < $3 || $2 > $4)); then
        problem "$1 in the settings is \"${2:0:40}\". It should be a number from $3 to $4."
    fi
}

# Whether the chosen screen is there, plugged in, and has the chosen size.
check_screen() {
    local folder names='' sizes='' found=no
    [[ $SCREEN =~ ^[A-Za-z0-9-]+$ ]] || return
    for folder in "$ROOT"/sys/class/drm/card*-*; do
        [[ -e $folder/status ]] || continue
        names+=" ${folder##*/card+([0-9])-}"
        [[ ${folder##*/} == card+([0-9])-"$SCREEN" ]] || continue
        found=yes
        if [[ $(<"$folder/status") == connected ]]; then
            SCREEN_CONNECTED=yes
            sizes+=" $(tr '\n' ' ' <"$folder/modes")"
        fi
    done
    if [[ $found == no && -n $names ]]; then
        problem "SCREEN in the settings is $SCREEN, and this computer has no such connector. It has:$names."
    elif [[ $SCREEN_CONNECTED == yes && -n ${sizes// /} && " $sizes " != *" ${WIDTH}x$HEIGHT "* ]]; then
        problem "The screen on $SCREEN has no size ${WIDTH}x$HEIGHT. Change WIDTH and HEIGHT in the settings."
    fi
}

# Whether that copy is there, and is the same as Arch's Gamescope now.
has_fast_gamescope() { cmp -s -- "$ROOT/$FAST_GAMESCOPE" "$ROOT/$ARCH_GAMESCOPE"; }

# Whether the owner went back to the old one. An update of Arch's Gamescope ends that.
uses_old_gamescope() {
    [[ -x $OLD_GAMESCOPE && -s $USE_OLD && $(<"$USE_OLD") == "$(arch_checksum)" ]]
}

arch_checksum() { sha256sum -- "$ROOT/$ARCH_GAMESCOPE" 2>/dev/null | cut -d' ' -f1; }

check_programs() {
    local name
    for name in gamescope steam; do
        command -v "$name" >/dev/null ||
            problem "${name^} is not installed. Install it with: sudo pacman -S $name"
    done
}

# Whether the Vulkan driver loads. Gamescope cannot start without one.
check_graphics() {
    local file library needs missing working=no amd=no vendor
    for vendor in "$ROOT"/sys/class/drm/card*/device/vendor; do
        [[ -r $vendor && $(<"$vendor") == 0x1002 ]] && amd=yes
    done
    for file in "$ROOT"/{etc,usr/share}/vulkan/icd.d/*.json; do
        [[ -r $file ]] || continue
        [[ $amd == yes && ${file##*/} != radeon_icd* ]] && continue
        library=$(sed -n 's/.*"library_path"[^"]*"\([^"]*\)".*/\1/p' "$file" | head -n 1)
        [[ $library == */lib32/* || ${file##*/} == *i686* ]] && continue
        [[ $library == /* ]] || library=/usr/lib/$library
        if [[ ! -e $ROOT$library ]]; then
            problem "The graphics driver is missing its file $library. Update everything with: sudo pacman -Syu"
            return
        fi
        if ! needs=$(ldd "$ROOT$library" 2>/dev/null); then
            problem "The graphics driver's file $library is damaged. Install its package again, which for an AMD card is: sudo pacman -S vulkan-radeon"
            return
        fi
        missing=$(awk '/not found/ {print $1}' <<<"$needs" | sort -u | tr '\n' ' ')
        if [[ -n $missing ]]; then
            problem "The graphics driver does not load, because of a missing file: ${missing% }. The driver and the rest of Arch are out of step. Take mesa and vulkan packages out of IgnorePkg in /etc/pacman.conf, then run: sudo pacman -Syu"
            return
        fi
        working=yes
    done
    [[ $working == yes ]] && return
    if [[ $amd == yes ]]; then
        problem "The graphics driver is not installed. Install it with: sudo pacman -S vulkan-radeon"
    else
        problem "No Vulkan graphics driver is installed. For an AMD card, install it with: sudo pacman -S vulkan-radeon"
    fi
}
