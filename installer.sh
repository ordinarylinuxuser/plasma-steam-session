#!/bin/bash
# Installs the Steam session, or updates it. Run it from any folder, as often as you
# like: sudo ./installer.sh
#
# It changes nothing until every check has passed. If a step fails after that, it
# puts back what was there. It never installs packages.

set -uo pipefail
umask 022
if (($#)); then
    echo "This installs or updates the Steam session, and takes no options: sudo $0" >&2
    exit 1
fi
((EUID == 0)) && export PATH=/usr/bin
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1
if [[ ! -r $HERE/usr/lib/steam-session/files.sh || ! -d $HERE/etc ]]; then
    echo "Files are missing next to the installer. Download the whole repository, not only this script." >&2
    exit 1
fi
# shellcheck source=usr/lib/steam-session/files.sh
. "$HERE/usr/lib/steam-session/files.sh" || exit 1

# Once there is something to undo, the exit does that.
fail() {
    echo "Stopped: $*" >&2
    exit 1
}

# --- Checks, which change nothing ------------------------------------------

find_root
find_owner
command -v pacman >/dev/null || fail "this needs Arch, and there is no pacman."
missing=$(pacman -T gamescope steam vulkan-radeon lib32-vulkan-radeon plasma-login-manager polkit)
code=$?
if [[ -n $missing ]]; then
    echo "These packages are needed first. Nothing was changed. Install them with:" >&2
    echo "    sudo pacman -S ${missing//$'\n'/ }" >&2
    exit 1
fi
((code == 0)) || fail "pacman cannot say which packages there are."

mapfile -d '' -t FILES < <(cd "$HERE" && find usr etc -type f -print0 | sort -z)
wait "$!" || fail "the files next to the installer cannot all be read. Download the whole repository again."
for file in "${FILES[@]}"; do
    is_our_place "$file" || fail "the file name $(printf '%q' "$file") cannot be used."
done

# --- What was there, to go back to ------------------------------------------

TOUCHED=() NEW_FOLDERS=()
# "yes" once there is a whole copy of STATE to go back to, or there was none.
STATE_COPIED=no

# Puts everything back as it was before this run.
# shellcheck disable=SC2329 # The trap below calls it.
undo() {
    local file n whole=yes
    trap '' INT TERM HUP
    echo "Putting back what was there." >&2
    for file in "${TOUCHED[@]}"; do
        remove_file "$file.$UNFINISHED"
        if [[ -e $UNDO/files/$file || -L $UNDO/files/$file ]]; then
            cp -a --remove-destination -- "$UNDO/files/$file" "$ROOT/$file" || {
                echo "Could not put back /$file. It is in $UNDO/files." >&2
                whole=no
            }
        else
            remove_file "$file"
        fi
    done
    if [[ $STATE_COPIED == yes ]]; then
        # Copied beside it first, so that the folder is never lost. An undo that was
        # stopped can have left a copy there.
        if [[ ! -d $UNDO/state ]]; then
            rm -rf -- "${STATE:?}" || whole=no
        elif ! { rm -rf -- "${STATE:?}.back" && cp -a -- "$UNDO/state" "$STATE.back" &&
            rm -rf -- "${STATE:?}" && mv -T -- "$STATE.back" "$STATE"; }; then
            echo "Could not put back $STATE. It is in $UNDO/state." >&2
            whole=no
        fi
    fi
    for ((n = ${#NEW_FOLDERS[@]} - 1; n >= 0; n--)); do remove_folder "${NEW_FOLDERS[n]}"; done
    systemctl daemon-reload
    [[ $whole == yes ]] && rm -rf -- "${UNDO:?}"
}
UNDO=$(mktemp -d) || fail "there is no room for a temporary folder."
# However this ends before the last step, what was there comes back.
trap undo EXIT
trap 'fail "it was interrupted."' INT TERM HUP

# Makes a folder and those above it. The new ones are written down first, so that the
# uninstaller knows them after a power cut.
make_folder() {
    local folder=$1
    [[ -d $ROOT/$folder ]] && return
    [[ $folder == */* ]] && { make_folder "${folder%/*}" || return; }
    printf '%s\n' "$folder" >>"$STATE/folders" && mkdir -- "$ROOT/$folder" && NEW_FOLDERS+=("$folder")
}

# Copies a file to go back to, if this run fails.
remember() { mkdir -p "$UNDO/files/${1%/*}" && cp -a -- "$ROOT/$1" "$UNDO/files/$1"; }

if [[ -d $STATE ]]; then
    cp -a -- "$STATE" "$UNDO/state" || fail "cannot copy $STATE."
fi
STATE_COPIED=yes
mkdir -p "$STATE/backup" "$STATE/kept" || fail "cannot write to $STATE."
[[ -e $STATE/first-install ]] || date +%s >"$STATE/first-install" || fail "cannot write to $STATE."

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
done >"$LIST.new" || fail "cannot write $LIST."
mv -fT -- "$LIST.new" "$LIST" || fail "cannot write $LIST."

for file in "${FILES[@]}"; do
    make_folder "${file%/*}" || fail "cannot make the folder of /$file."
    mode=644
    [[ -x $HERE/$file ]] && mode=755
    TOUCHED+=("$file")
    # Copied beside it, then moved, so that there is never half a file.
    install -m "$mode" -- "$HERE/$file" "$ROOT/$file.$UNFINISHED" || fail "cannot install /$file."
    mv -fT -- "$ROOT/$file.$UNFINISHED" "$ROOT/$file" || fail "cannot install /$file."
    is_unchanged "$file" || fail "/$file did not arrive whole."
done

# Files an earlier version had, and this one does not.
while IFS= read -r file; do
    is_our_place "$file" && [[ " ${FILES[*]} " != *" $file "* && -e $ROOT/$file ]] || continue
    remember "$file" || fail "cannot copy /$file."
    TOUCHED+=("$file")
    if ! grep -q "^$(checksum "$ROOT/$file")  $file\$" "$UNDO/state/installed"; then
        keep "$file" || fail "cannot copy /$file."
        echo "You had changed /$file. Your copy is in $STATE/kept/$file"
    fi
    remove_file "$file" || fail "cannot remove the old /$file."
    # What was there before us comes back now, since the list no longer names it.
    if [[ -e $STATE/backup/$file || -L $STATE/backup/$file ]]; then
        mv -T -- "$STATE/backup/$file" "$ROOT/$file" || fail "cannot put back /$file."
        echo "Put back /$file, which this version does not replace any more."
    fi
done <<<"$old_list"

# The link to the one allowed login.
if [[ -e $ROOT/$LOGIN_LINK || -L $ROOT/$LOGIN_LINK ]]; then
    remember "$LOGIN_LINK" || fail "cannot copy /$LOGIN_LINK."
fi
TOUCHED+=("$LOGIN_LINK")
make_folder "${LOGIN_LINK%/*}" || fail "cannot make the folder of /$LOGIN_LINK."
ln -sfT -- "/$LOGIN_FILE" "$ROOT/$LOGIN_LINK" || fail "cannot make /$LOGIN_LINK."

# The session works without this copy, so a failure here is only told.
if [[ -e $ROOT/$FAST_GAMESCOPE ]]; then
    remember "$FAST_GAMESCOPE" || fail "cannot copy /$FAST_GAMESCOPE."
fi
TOUCHED+=("$FAST_GAMESCOPE")
"$ROOT/usr/lib/steam-session/fast-gamescope"

systemctl daemon-reload || fail "systemd did not take the new files."
"$ROOT/usr/lib/steam-session/login-once" clear || fail "cannot prepare the login manager's settings."

# --- The owner's own files --------------------------------------------------

# The screen settings of the script from before go into the settings file.
settings=$OWNER_HOME/.config/steam-session/settings.conf
# An empty file is one that a full disk left.
if [[ ! -e $settings || (-f $settings && ! -s $settings) ]]; then
    before=$STATE/kept/usr/bin/gamescope-session
    new=$(<"$HERE/usr/lib/steam-session/settings.default")
    if [[ -r $before ]]; then
        for pair in SCREEN:-O WIDTH:-W HEIGHT:-H REFRESH:-r; do
            value=$(grep -v '^ *#' "$before" | grep -oE -- "(^| )${pair#*:} +[A-Za-z0-9-]+" | head -n 1 | awk '{print $2}')
            [[ -n $value ]] && new=$(awk -v key="${pair%%:*}" -v value="$value" -F= '$1 == key { $0 = key "=" value } 1' <<<"$new")
        done
    fi
    # Written beside it, then moved, so that there is never half a file.
    # shellcheck disable=SC2016 # The owner's shell expands it.
    as_owner bash -c 'mkdir -p "${1%/*}" && cat >"$1.$2" && mv -fT -- "$1.$2" "$1"' - "$settings" "$UNFINISHED" <<<"$new" || fail "cannot write $settings."
    echo "Your screen settings are in $settings"
fi
# shellcheck disable=SC2016 # The owner's shell expands it.
as_owner bash -c 'folder=$(xdg-user-dir DESKTOP) && [[ -d $folder ]] && install -m 755 "$1" "$folder/"' - "$ROOT/$ICON" ||
    echo "The icon could not be put on your desktop. It is in the application menu, as Return to Gaming Mode."

# Plasma's own systemd takes the new files. Without Plasma running, the next login does.
as_owner systemctl --user daemon-reload 2>/dev/null
as_owner systemctl --user is-active --quiet plasma-workspace.target 2>/dev/null &&
    as_owner systemctl --user restart steam-session-notice.path

trap - EXIT INT TERM HUP
rm -rf -- "${UNDO:?}"
echo "Installed. Checking the setup:"
echo
# What the check finds is for the owner to see to. The install itself is done.
as_owner "$ROOT/usr/bin/steam-session-check"
exit 0
