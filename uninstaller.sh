#!/bin/bash
# Removes the Steam session, and only that: sudo ./uninstaller.sh
# Your settings and logs stay, unless you add --purge.

set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1
# shellcheck source=usr/lib/steam-session/files.sh
. "$HERE/usr/lib/steam-session/files.sh" || exit 1

PURGE=no
case ${1:-} in
    '') ;;
    --purge) PURGE=yes ;;
    *)
        echo "Say nothing, or --purge to remove your settings and logs too." >&2
        exit 1
        ;;
esac
find_owner
WRONG=0
wrong() {
    echo "$*" >&2
    WRONG=1
}

# First, so that no login without a password is left, whatever happens after.
systemctl stop steam-session-disarm.service 2>/dev/null
remove_file etc/plasmalogin.conf.d/zz-steam-session.conf ||
    wrong "Could not remove /etc/plasmalogin.conf.d/zz-steam-session.conf. Remove it by hand, or the computer may log in without a password."

if [[ -r $LIST ]]; then
    # shellcheck disable=SC2016 # The owner's shell expands it.
    as_owner bash -c 'icon=$(xdg-user-dir DESKTOP)/${1##*/}; if cmp -s "$1" "$icon"; then rm -f -- "${icon:?}"; fi' - "$ROOT/$ICON"
    while read -r _ file; do
        # Only places we install to, whatever the list says.
        if ! is_our_place "$file"; then
            wrong "Skipped a line of $LIST: ${file:0:80}"
            continue
        fi
        if [[ -e $ROOT/$file ]] && ! is_unchanged "$file"; then
            keep "$file" && echo "You had changed /$file. Your copy is in $STATE/kept/$file"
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
    if ((WRONG)); then
        echo "Not everything could be removed. Run it again once the above is solved." >&2
        exit 1
    fi
    rm -rf -- "${STATE:?}/backup"
    rm -f -- "${STATE:?}/installed" "${STATE:?}/folders" "${STATE:?}/first-install"
    echo "The Steam session is removed."
else
    echo "The Steam session is not installed, so there is nothing to remove."
fi
remove_folder etc/plasmalogin.conf.d

settings=$OWNER_HOME/.config/steam-session
logs=$OWNER_HOME/.local/state/steam-session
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
