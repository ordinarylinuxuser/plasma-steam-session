#!/bin/bash
# Plasma runs this at the end of every logout. After Return to Gaming Mode, it
# lets the login screen open the Steam session once without a password.

set -uo pipefail
# shellcheck source=usr/lib/steam-session/paths.sh
. "${STEAM_SESSION_ROOT:-}/usr/lib/steam-session/paths.sh" || exit 1
note=${XDG_RUNTIME_DIR:-/run/user/$UID}/$SWITCH_NOTE
[[ -f $note && $(<"$note") == steam ]] || exit 0
rm -f "$note"
failed=$HOME/$SWITCH_FAILED
if answer=$(pkexec --disable-internal-agent "${STEAM_SESSION_ROOT:-}/usr/lib/steam-session/login-once" allow steam 2>&1); then
    rm -f "$failed"
else
    # Plasma is closing, so nothing can be shown. steam-session-check says it.
    mkdir -p "${failed%/*}"
    printf '%s The login screen will ask for a password: %s\n' "$(date '+%F %T')" "$answer" >"$failed"
fi
