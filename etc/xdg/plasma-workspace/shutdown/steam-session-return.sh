#!/bin/bash
# Plasma runs this at the end of every logout. After Return to Gaming Mode, it
# lets the login screen open the Steam session once without a password.

note=${XDG_RUNTIME_DIR:-/run/user/$UID}/steam-session-next
[[ -f $note && $(<"$note") == steam ]] || exit 0
rm -f "$note"
exec pkexec --disable-internal-agent "${STEAM_SESSION_ROOT:-}/usr/lib/steam-session/login-once" allow steam
