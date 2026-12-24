#!/bin/bash
# Plasma runs this at the end of every logout. After Return to Gaming Mode, it
# lets the login screen open the Steam session once without a password.

note=${XDG_RUNTIME_DIR:-/run/user/$UID}/steam-session-next
[[ -f $note && $(<"$note") == steam ]] || exit 0
rm -f "$note"
folder=$HOME/.local/state/steam-session
if answer=$(pkexec --disable-internal-agent "${STEAM_SESSION_ROOT:-}/usr/lib/steam-session/login-once" allow steam 2>&1); then
    rm -f "$folder/last-switch-failed"
else
    # Plasma is closing, so nothing can be shown. steam-session-check says it.
    mkdir -p "$folder"
    printf '%s The login screen will ask for a password: %s\n' "$(date '+%F %T')" "$answer" >"$folder/last-switch-failed"
fi
