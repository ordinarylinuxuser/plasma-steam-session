#!/bin/bash
# Removes the Steam session, and only that: sudo ./uninstaller.sh
# Your settings and logs stay, unless you add --purge.

set -uo pipefail
((EUID == 0)) && export PATH=/usr/bin
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1
# shellcheck source=usr/lib/steam-session/files.sh
. "$HERE/usr/lib/steam-session/files.sh" || exit 1

PURGE=no
(($# < 2)) || set -- too many
case ${1:-} in
    '') ;;
    --purge) PURGE=yes ;;
    *)
        echo "Say nothing, or --purge to remove your settings and logs too." >&2
        exit 1
        ;;
esac
find_root
find_owner
WRONG=0
wrong() {
    echo "$*" >&2
    WRONG=1
}

# First, so that no login without a password is left, whatever happens after.
systemctl stop steam-session-login.service 2>/dev/null
remove_file "$LOGIN_LINK" || wrong "Could not remove /$LOGIN_LINK. Remove it by hand."

if [[ -e $LIST && ! -s $LIST ]]; then
    echo "The list of installed files, $LIST, is empty, so nothing was removed. Run the installer again, and then this." >&2
    exit 1
elif [[ -r $LIST ]]; then
    as_owner systemctl --user stop steam-session-notice.path steam-session-notice.service 2>/dev/null
    # shellcheck disable=SC2016 # The owner's shell expands it.
    as_owner bash -c 'icon=$(xdg-user-dir DESKTOP)/${1##*/}; if cmp -s "$1" "$icon"; then rm -f -- "${icon:?}"; fi' - "$ROOT/$ICON"
    for file in "$FAST_GAMESCOPE" "$FAST_GAMESCOPE.$UNFINISHED"; do
        remove_file "$file" || wrong "Could not remove /$file"
    done
    while read -r _ file; do
        # Only places we install to, whatever the list says.
        if ! is_our_place "$file"; then
            echo "Skipped a line of $LIST that names no place of ours: $(printf '%q' "${file:0:80}")" >&2
            continue
        fi
        if [[ -e $ROOT/$file ]] && ! is_unchanged "$file"; then
            if ! keep "$file"; then
                wrong "You had changed /$file, and it could not be copied to $STATE/kept. So it was left where it is."
                continue
            fi
            echo "You had changed /$file. Your copy is in $STATE/kept/$file"
        fi
        if [[ -e $STATE/backup/$file || -L $STATE/backup/$file ]]; then
            if cp -a --remove-destination -- "$STATE/backup/$file" "$ROOT/$file"; then
                echo "Put back /$file"
            else
                wrong "Could not put back /$file. It is in $STATE/backup/$file"
            fi
            continue
        fi
        remove_file "$file" || wrong "Could not remove /$file"
    done <"$LIST"
    # The folders we made, the inner ones first, when nothing else is in them.
    if [[ -r $STATE/folders ]]; then
        while IFS= read -r folder; do remove_folder "$folder"; done < <(sort -ru "$STATE/folders")
    fi
    systemctl daemon-reload
    as_owner systemctl --user daemon-reload 2>/dev/null
    if ((WRONG)); then
        echo "Not everything could be removed. Run it again once the above is solved." >&2
        exit 1
    fi
    rm -rf -- "${STATE:?}/backup"
    rm -f -- "${STATE:?}/installed" "${STATE:?}/folders" "${STATE:?}/first-install" "${ROOT:?}/${UPDATED:?}"
    echo "The Steam session is removed."
else
    echo "The Steam session is not installed, so there is nothing to remove."
fi

settings=$OWNER_HOME/.config/steam-session
logs=$OWNER_HOME/$LOG_FOLDER
for file in "$OLD_GAMESCOPE" "$OLD_GAMESCOPE.$UNFINISHED" "$USE_OLD" "$UPDATE_CHECKED" "$SWITCH_FAILED"; do
    as_owner rm -f -- "${OWNER_HOME:?}/${file:?}"
done
if [[ $PURGE == yes ]]; then
    as_owner rm -rf -- "${settings:?}" "${logs:?}" && echo "Your settings and logs are removed too."
    rm -rf -- "${STATE:?}"
else
    [[ -d $settings || -d $logs ]] &&
        echo "Your settings are still in $settings, and the logs in $logs. To remove them: sudo $0 --purge"
    # Empty folders go, and copies of the owner's scripts stay.
    find "${STATE:?}" -depth -type d -empty -delete 2>/dev/null
    [[ -d $STATE/kept ]] && echo "Older copies of scripts are still in $STATE/kept."
fi
exit "$WRONG"
