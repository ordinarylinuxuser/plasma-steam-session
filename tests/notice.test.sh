#!/bin/bash
# Tests of the notice after an update that broke something (SES-14).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1

# A computer where the check says what is in $HOME/says, and Plasma shows notices.
ready() {
    computer
    STATE=$BOX/var/lib/steam-session
    mkdir -p "$STATE"
    printf '#!/bin/bash\necho ran >>"$HOME/checks"\ncat "$HOME/says"\n! grep -q WRONG "$HOME/says"\n' >"$BOX/usr/bin/steam-session-check"
    echo "OK     Graphics driver" >"$HOME/says"
    : >"$HOME/notices" && : >"$HOME/checks"
    stub busctl 'printf "%s|" "$@" >>"$HOME/notices"; echo >>"$HOME/notices"; echo "u 7"'
}
update() { # what pacman's hook does, a moment later each time
    NOW=$((${NOW:-1700000000} + 60))
    touch -d "@$NOW" "$STATE/updated"
}
look() { run bash "$BOX/usr/lib/steam-session/update-notice"; }
notices() { wc -l <"$HOME/notices"; }
checks() { wc -l <"$HOME/checks"; }
BROKEN="WRONG  Graphics driver: a missing file: libx.so <b>&"

ready
look
check "with no update yet, it does not check" equal "$CODE $(checks)" "0 0"
update
look
check "SES-14.1 after an update, the check runs" equal "$(checks)" 1
check "SES-14.3 when all is well, nothing shows" equal "$(notices)" 0
look
check "the next login does not check again" equal "$(checks)" 1

printf '%s\nWRONG  Installed files: one\nOK     Login manager\n' "$BROKEN" >"$HOME/says"
update
look
shown=$(<"$HOME/notices")
check "SES-14.2 the notice names the first problem" has "$shown" "Graphics driver: a missing file: libx.so"
check "SES-14.2 and says there are more" has "$shown" "And 1 more."
check "SES-14.2 and how to see them" has "$shown" "run steam-session-check"
check "its text is not read as markup" has "$shown" "&lt;b&gt;&amp;"
look
check "SES-14.2 the next login does not tell it again" equal "$(notices)" 1
update
look
check "nor does an update that changes nothing about it" equal "$(checks) $(notices)" "3 1"
echo "$BROKEN" >"$HOME/says"
update
look
check "another set of problems is told" equal "$(notices)" 2
echo "OK     Graphics driver" >"$HOME/says"
update
look
echo "$BROKEN" >"$HOME/says"
update
look
check "a problem that comes back is told again" equal "$(notices)" 3

ready
echo "$BROKEN" >"$HOME/says"
update
stub busctl 'exit 1'
look
check "with no way to show it, it fails" equal "$CODE" 1
stub busctl 'echo shown >>"$HOME/notices"'
look
check "SES-14.2 and the next login shows it" equal "$(notices)" 1
printf '#!/bin/bash\nexit 1\n' >"$BOX/usr/bin/steam-session-check"
stub busctl 'printf "%s|" "$@" >>"$HOME/notices"'
update
look
check "a check that cannot run is told too" has "$(<"$HOME/notices")" "The setup check could not run."
ready
printf '#!/bin/bash\necho ran >>"$HOME/checks"\n(($(wc -l <"$HOME/checks") == 1)) && touch "$STEAM_SESSION_ROOT/var/lib/steam-session/updated"\nexit 0\n' >"$BOX/usr/bin/steam-session-check"
update
look
check "an update during the check is checked too" equal "$(checks)" 2
printf '#!/bin/bash\necho ran >>"$HOME/checks"\nsleep 0.02; touch "$STEAM_SESSION_ROOT/var/lib/steam-session/updated"\n' >"$BOX/usr/bin/steam-session-check"
: >"$HOME/checks"
update
look
check "TEST-004 updates without end do not keep it going" equal "$(checks)" 3
ready
printf 'WRONG  Installed files: %s\n' "$(printf 'x%.0s' {1..900})" >"$HOME/says"
update
look
check "TEST-004 a long problem is cut" test "$(wc -c <"$HOME/notices")" -lt 900
check "TEST-004 and still says how to see it" has "$(<"$HOME/notices")" "run steam-session-check"

hook=$(<"$REPO/etc/pacman.d/hooks/steam-session-notice.hook")
for part in "Operation = Upgrade" "Target = *" "When = PostTransaction"; do
    check "SES-14.1 the hook has: $part" has "$hook" "$part"
done
check "SES-14.4 the update only touches a file" grep -qx "Exec = /usr/bin/touch /var/lib/steam-session/updated" "$REPO/etc/pacman.d/hooks/steam-session-notice.hook"
check "SES-14.2 Plasma waits for that file" grep -qx "PathChanged=/var/lib/steam-session/updated" "$REPO/usr/lib/systemd/user/steam-session-notice.path"

finish
