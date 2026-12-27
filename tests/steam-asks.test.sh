#!/bin/bash
# Tests of what Steam gets in the session: picture and sound (SES-05, SES-06), and
# the answers to what it asks of SteamOS (SES-07).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1

computer
run bash "$BOX/usr/bin/gamescope-session"
given=$(<"$HOME/environment")
check "SES-05.1 games can reach HDR" has "$given" "ENABLE_GAMESCOPE_WSI=1"
check "SES-05.3 Steam's screen choice is kept" has "$given" "GAMESCOPE_MODE_SAVE_FILE=$HOME/.config/gamescope/modes.cfg"
check "SES-05.4 HDR and variable refresh rate are Steam's to turn on" lacks "$(<"$HOME/called")" "--hdr"
check "SES-06.1 the overlay is there" has "$(<"$HOME/called")" "--mangoapp"
check "SES-06.2 Steam handles the volume keys" has "$given" "STEAM_ENABLE_VOLUME_HANDLER=1"
check "SES-07.1 no time zone of our own" lacks "$given" "TZ="

# --- What Steam asks of SteamOS -------------------------------------------
computer
for tool in pacman sudo pkexec timedatectl systemctl; do stub "$tool" "echo $tool >>\"\$HOME/changed\""; done
helpers=$BOX/usr/bin/steamos-polkit-helpers
for question in "" check "--supports-duplicate-detection" "--enable-duplicate-detection check"; do
    # The words are separate arguments, as Steam passes them.
    # shellcheck disable=SC2086
    run "$helpers/steamos-update" $question
    check "SES-07.3 no updates, for '$question'" equal "$CODE" 7
done
run "$helpers/steamos-select-branch" -c
check "SES-07.3 the channel has a name" equal "$OUT" stable
run "$helpers/steamos-select-branch" -l
check "SES-07.3 it is the only one" equal "$OUT" stable
run "$helpers/steamos-select-branch" stable
check "SES-07.3 choosing it is no error" equal "$CODE" 0
run "$helpers/jupiter-biosupdate" check
check "SES-07.3 no firmware updates" equal "$CODE" 0
run "$helpers/steamos-set-timezone" Europe/Paris
check "SES-07.2 picking a time zone is no error" equal "$CODE" 0
check "SES-07.2 SES-07.4 nothing was changed on the computer" test ! -e "$HOME/changed"

finish
