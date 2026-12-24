#!/bin/bash
# Installs the Steam session, or updates it. Run it from any folder, as often as you
# like: sudo ./installer.sh
#
# It changes nothing until every check has passed. If a step fails after that, it
# puts back what was there. It never installs packages.

set -u
umask 022
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1
if [[ ! -r $HERE/usr/lib/steam-session/files.sh ]]; then
    echo "Files are missing next to the installer. Download the whole repository, not only this script." >&2
    exit 1
fi
# shellcheck source=usr/lib/steam-session/files.sh
. "$HERE/usr/lib/steam-session/files.sh"

fail() {
    echo "Stopped: $*" >&2
    [[ -n ${UNDO:-} ]] && undo
    exit 1
}

# --- Checks, which change nothing ------------------------------------------

find_owner
command -v pacman >/dev/null || fail "this needs Arch, and there is no pacman."
missing=$(pacman -T gamescope steam vulkan-radeon lib32-vulkan-radeon plasma-login-manager polkit)
if [[ -n $missing ]]; then
    echo "These packages are needed first. Nothing was changed. Install them with:" >&2
    echo "    sudo pacman -S ${missing//$'\n'/ }" >&2
    exit 1
fi
[[ -z $(pacman -T mangohud) ]] ||
    echo "MangoHud is not installed, so there is no performance overlay. To get it: sudo pacman -S mangohud"

mapfile -t FILES < <(cd "$HERE" && find usr etc -type f | sort)
for file in "${FILES[@]}"; do
    is_our_place "$file" || fail "the file name $file cannot be used."
done

# --- What was there, to go back to ------------------------------------------

UNDO=$(mktemp -d) || fail "there is no room for a temporary folder."
trap 'fail "it was interrupted."' INT TERM HUP
TOUCHED=() NEW_FOLDERS=()

# Puts every file back as it was before this run.
undo() {
    local file n
    trap '' INT TERM HUP
    echo "Putting back what was there." >&2
    for file in "${TOUCHED[@]}"; do
        remove_file "$file.steam-session-new"
        if [[ -e $UNDO/files/$file ]]; then
            cp -a --remove-destination -- "$UNDO/files/$file" "$ROOT/$file" ||
                echo "Could not put back /$file. It is in $UNDO/files." >&2
        else
            remove_file "$file"
        fi
    done
    rm -rf -- "${STATE:?}"
    [[ -d $UNDO/state ]] && cp -a -- "$UNDO/state" "$STATE"
    for ((n = ${#NEW_FOLDERS[@]} - 1; n >= 0; n--)); do remove_folder "${NEW_FOLDERS[n]}"; done
    systemctl daemon-reload
}

# Makes a folder and those above it, and remembers the new ones.
make_folder() {
    local folder=$1
    [[ -d $ROOT/$folder ]] && return
    [[ $folder == */* ]] && { make_folder "${folder%/*}" || return; }
    mkdir -- "$ROOT/$folder" && NEW_FOLDERS+=("$folder")
}

# Copies a file to go back to, if this run fails.
remember() { mkdir -p "$UNDO/files/${1%/*}" && cp -a -- "$ROOT/$1" "$UNDO/files/$1"; }

if [[ -d $STATE ]]; then
    cp -a -- "$STATE" "$UNDO/state" || fail "cannot copy $STATE."
fi
mkdir -p "$STATE/backup" "$STATE/kept" || fail "cannot write to $STATE."
[[ -e $STATE/first-install ]] || date +%s >"$STATE/first-install"

for file in "${FILES[@]}"; do
    [[ -e $ROOT/$file || -L $ROOT/$file ]] || continue
    remember "$file" || fail "cannot copy /$file."
    if is_ours "$file"; then
        # One of ours that the owner has changed since. The change is worth a copy.
        is_unchanged "$file" && continue
        keep "$file" || fail "cannot copy /$file."
        echo "You had changed /$file. Your copy is in $STATE/kept/$file"
    elif is_from_before "$file"; then
        keep "$file" || fail "cannot copy /$file."
    else
        mkdir -p "$STATE/backup/${file%/*}" || fail "cannot back up /$file."
        cp -a -- "$ROOT/$file" "$STATE/backup/$file" || fail "cannot back up /$file."
        echo "/$file was not from here. The uninstaller puts it back, from $STATE/backup/$file"
    fi
done

# --- The files --------------------------------------------------------------

old_list=$(sed 's/^[^ ]* *//' "$LIST" 2>/dev/null)
# The list comes first, so that the uninstaller can clean up after a power cut.
for file in "${FILES[@]}"; do
    printf '%s  %s\n' "$(checksum "$HERE/$file")" "$file"
done >"$LIST" || fail "cannot write $LIST."

for file in "${FILES[@]}"; do
    make_folder "${file%/*}" || fail "cannot make the folder of /$file."
    mode=644
    [[ -x $HERE/$file ]] && mode=755
    TOUCHED+=("$file")
    # Copied beside it, then moved, so that there is never half a file.
    install -m "$mode" -- "$HERE/$file" "$ROOT/$file.steam-session-new" || fail "cannot install /$file."
    mv -fT -- "$ROOT/$file.steam-session-new" "$ROOT/$file" || fail "cannot install /$file."
    is_unchanged "$file" || fail "/$file did not arrive whole."
done
((${#NEW_FOLDERS[@]})) && printf '%s\n' "${NEW_FOLDERS[@]}" >>"$STATE/folders"

# Files an earlier version had, and this one does not.
while IFS= read -r file; do
    is_our_place "$file" && [[ " ${FILES[*]} " != *" $file "* && -e $ROOT/$file ]] || continue
    remember "$file" || fail "cannot copy /$file."
    TOUCHED+=("$file")
    remove_file "$file" || fail "cannot remove the old /$file."
done <<<"$old_list"

systemctl daemon-reload || fail "systemd did not take the new files."
"$ROOT/usr/lib/steam-session/login-once" clear || fail "cannot prepare the login manager's settings."

# --- The owner's own files --------------------------------------------------

# The screen settings of the script from before go into the settings file.
settings=$OWNER_HOME/.config/steam-session/settings.conf
if [[ ! -e $settings ]]; then
    before=$STATE/kept/usr/bin/gamescope-session
    new=$(<"$HERE/usr/lib/steam-session/settings.default")
    if [[ -r $before ]]; then
        for pair in SCREEN:-O WIDTH:-W HEIGHT:-H REFRESH:-r; do
            value=$(grep -v '^ *#' "$before" | grep -oE -- "(^| )${pair#*:} +[A-Za-z0-9-]+" | head -n 1 | awk '{print $2}')
            [[ -n $value ]] && new=$(awk -v key="${pair%%:*}" -v value="$value" -F= '$1 == key { $0 = key "=" value } 1' <<<"$new")
        done
    fi
    # shellcheck disable=SC2016 # The owner's shell expands it.
    as_owner bash -c 'mkdir -p "${1%/*}" && cat >"$1"' - "$settings" <<<"$new" || fail "cannot write $settings."
    echo "Your screen settings are in $settings"
fi
# shellcheck disable=SC2016 # The owner's shell expands it.
as_owner bash -c 'folder=$(xdg-user-dir DESKTOP) && [[ -d $folder ]] && install -m 755 "$1" "$folder/"' - "$ROOT/$ICON" ||
    echo "The icon could not be put on your desktop. It is in the application menu, as Return to Gaming Mode."

trap - INT TERM HUP
rm -rf -- "${UNDO:?}"
echo "Installed. Checking the setup:"
echo
# What the check finds is for the owner to see to. The install itself is done.
as_owner "$ROOT/usr/bin/steam-session-check"
exit 0
