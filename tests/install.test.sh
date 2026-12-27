#!/bin/bash
# Tests of installing and updating (SES-10), checking (SES-09), and removing (SES-11).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1

# A computer without the session, and a copy of the repo to install from.
bare() {
    computer
    SOURCE=$HOME/repo
    mkdir -p "$SOURCE" && mv "$BOX/usr" "$BOX/box-usr"
    cp -R "$REPO/usr" "$REPO/etc" "$REPO/installer.sh" "$REPO/uninstaller.sh" "$SOURCE/"
    mkdir -p "$BOX/usr/bin" "$BOX/usr/lib" "$BOX/usr/share/vulkan/icd.d" "$BOX/usr/share/wayland-sessions" "$BOX/var/lib" "$HOME/Desktop"
    cp "$BOX/box-usr/share/vulkan/icd.d/radeon_icd.json" "$BOX/usr/share/vulkan/icd.d/"
    : >"$BOX/usr/lib/libvulkan_radeon.so"
    : >"$BOX/usr/share/wayland-sessions/plasma.desktop"
    mv "$BOX/box-usr" "$WORK/spare.$RANDOM$RANDOM"
    rm "$LINK" && rmdir "${LINK%/*}"
    rm -r "${BOX:?}/etc/pacman.d" "${BOX:?}/etc/xdg"
    rm "$LOGIN" && rmdir "${LOGIN%/*}"
    STATE=$BOX/var/lib/steam-session
    mkdir -p "$HOME/.local/share/Steam/ubuntu12_32" "$HOME/.local/share/Steam/steamapps"
    printf 'x\0steamos-session-select\0/usr/bin/steamos-polkit-helpers/steamos-update\0steamos-polkit-helpers/jupiter-fan-control\0' >"$HOME/.local/share/Steam/ubuntu12_32/steamui.so"
    echo 'steamos-polkit-helpers/steamos-from-a-game' >"$HOME/.local/share/Steam/steamapps/game"
    # The one in PATH and the installed one are the same, as on a real computer.
    cp "$BOX/stubs/gamescope" "$BOX/usr/bin/gamescope"
    stub setcap :
    stub getcap 'echo "$1 cap_sys_nice=eip"'
    # pacman -T names what is missing, and -Qo knows no owner of a file.
    stub pacman 'echo "pacman $*" >>"$HOME/called"; [[ $1 == -T ]] && exit 0; exit 1'
    stub xdg-user-dir 'echo "$HOME/Desktop"'
    stub systemctl 'echo "systemctl $*" >>"$HOME/called"
        [[ $1 == is-active || $2 == is-active ]] && exit 3
        case "$*" in *" Id "*) echo plasmalogin.service ;; *DropInPaths*) echo /usr/lib/systemd/system/plasmalogin.service.d/steam-session.conf ;; *Timestamp*) echo "@$(($(date +%s) + 60))" ;; esac'
}
install() { run "$SOURCE/installer.sh"; }
remove() { run "$SOURCE/uninstaller.sh" "$@"; }
verify() { run bash "$BOX/usr/bin/steam-session-check"; }
# Everything on the computer but the owner's home, as one text to compare.
picture() { (cd "$BOX" && find usr etc var -printf '%y %m %p ' -a \( -type f -exec sha256sum {} \; -o -printf '\n' \) | sort); }

# --- Installing -----------------------------------------------------------
bare
before=$(picture)
cd / || exit 1
install
check "SES-10.1 it installs, from another folder" equal "$CODE" 0
check "SES-10.6 it ends with the check" has "$OUT" "Everything the Steam session needs is there."
while IFS= read -r file; do
    check "SES-10.1 /$file is there" cmp "$REPO/$file" "$BOX/$file"
done < <(cd "$REPO" && find usr etc -type f)
check "SES-05.5 the session's own Gamescope is there" cmp "$BOX/usr/bin/gamescope" "$BOX/usr/lib/steam-session/gamescope"
check "SES-05.5 and the check has nothing to say about it" lacks "$OUT" "normal priority"
check "scripts can be run" test -x "$BOX/usr/lib/steam-session/login-once"
check "the login manager is led to an empty file" test -L "$LINK" -a -f "$LOGIN" -a ! -s "$LOGIN"
check "SES-03.1 the icon is on the desktop" test -x "$HOME/Desktop/steam-session-return.desktop"
check "SES-04.2 the settings file is there" test -f "$HOME/.config/steam-session/settings.conf"
check "SES-10.2 no package is installed" lacks "$(grep pacman "$HOME/called")" "-S"
once=$(picture)
echo 'REFRESH=144' >>"$HOME/.config/steam-session/settings.conf"
install
check "SES-10.1 a second run is fine" equal "$CODE" 0
check "SES-10.1 and gives the same" equal "$(picture)" "$once"
check "SES-04.3 it leaves my settings" grep -q '^REFRESH=144' "$HOME/.config/steam-session/settings.conf"
check "nothing half copied is left" test -z "$(find "$BOX" -name '*.steam-session-new')"

# --- Removing -------------------------------------------------------------
remove
check "SES-11.1 it removes the session" equal "$CODE" 0
check "SES-11.1 SES-11.6 the computer is as it was" equal "$(picture)" "$before"
check "SES-11.4 no login without a password is left" test ! -L "$LINK" -a ! -s "$LOGIN"
check "SES-11.4 one that is allowed right now is stopped first" grep -q "^systemctl stop steam-session-login.service" "$HOME/called"
check "the icon is gone" test ! -e "$HOME/Desktop/steam-session-return.desktop"
check "SES-11.3 my settings stay" test -f "$HOME/.config/steam-session/settings.conf"
check "SES-11.3 and it says where" has "$OUT" "$HOME/.config/steam-session"
remove
check "SES-11.5 again, there is nothing to remove" has "$OUT" "nothing to remove"
check "SES-11.5 which is no error" equal "$CODE" 0
install
mkdir -p "$HOME/.local/state/steam-session"
touch "$HOME/.local/state/steam-session/"{gamescope.before,use-gamescope-before,update-checked,last-switch-failed,session-1.log}
touch "$STATE/updated"
check "without Plasma running, nothing waits for updates yet" lacks "$(<"$HOME/called")" "restart steam-session-notice.path"
stub systemctl 'echo "systemctl $*" >>"$HOME/called"'
install
check "TEST-004 with Plasma running, it waits for updates at once" grep -q "^systemctl --user restart steam-session-notice.path" "$HOME/called"
remove
check "SES-14 the mark of an update goes too" test ! -e "$STATE"
check "SES-14 Plasma stops waiting for updates" grep -q "^systemctl --user stop steam-session-notice.path" "$HOME/called"
check "SES-13.5 the kept Gamescope goes, and the logs stay" equal "$(ls "$HOME/.local/state/steam-session")" session-1.log
install
remove --purge
check "SES-11.3 --purge removes the settings" test ! -e "$HOME/.config/steam-session"
check "SES-11.3 --purge removes the logs" test ! -e "$HOME/.local/state/steam-session"
check "SES-11.3 and nothing else of mine" test -d "$HOME/.local/share/Steam"

bare
before=$(picture)
install
echo half >"$BOX/usr/lib/steam-session/gamescope.steam-session-new"
remove
check "ERR-008 a copy that a power cut left goes too" equal "$(picture)" "$before"

# --- The scripts from before ----------------------------------------------
bare
mkdir -p "$BOX/usr/bin/steamos-polkit-helpers"
printf '#!/bin/bash\n# gamescope -O HDMI-A-1\ngamescope \\\n    $MANGOAPP_FLAG \\\n    -O DP-2 -r 144 -W 2560 -H 1440 -e -- steam -steamdeck -steamos3' >"$BOX/usr/bin/gamescope-session"
echo old >"$BOX/usr/bin/steamos-polkit-helpers/steamos-update"
cp "$BOX/usr/bin/gamescope-session" "$BOX/old-session"
install
settings=$(<"$HOME/.config/steam-session/settings.conf")
check "SES-10.5 today's scripts are replaced" cmp "$REPO/usr/bin/gamescope-session" "$BOX/usr/bin/gamescope-session"
for line in SCREEN=DP-2 WIDTH=2560 HEIGHT=1440 REFRESH=144; do
    check "SES-10.5 $line moves to the settings" has "$settings" "$line"
done
check "a copy of my script is kept" cmp "$BOX/old-session" "$STATE/kept/usr/bin/gamescope-session"
remove
check "removing does not bring the old scripts back" test ! -e "$BOX/usr/bin/gamescope-session"
check "it says where the old copies are" has "$OUT" "$STATE/kept"

# --- Files from someone else ----------------------------------------------
bare
stub pacman '[[ $1 == -T ]] && exit 0; [[ $1 == -Qo && $2 == /usr/bin/steamos-update ]]'
echo theirs >"$BOX/usr/bin/steamos-update"
mkdir -p "$BOX/usr/share/applications" && echo mine >"$BOX/usr/share/applications/steam-session-return.desktop"
before=$(picture)
install
check "SES-10.4 it says where the backup is" has "$OUT" "$STATE/backup/usr/bin/steamos-update"
check "SES-10.4 the backup is whole" equal "$(<"$STATE/backup/usr/bin/steamos-update")" theirs
install
check "SES-10.4 an update keeps the first backup" equal "$(<"$STATE/backup/usr/bin/steamos-update")" theirs
remove
check "SES-11.2 their files are put back" equal "$(picture)" "$before"
bare
install
echo '# my change' >>"$BOX/usr/bin/steamos-update"
install
check "a script I changed is kept aside" grep -q 'my change' "$STATE/kept/usr/bin/steamos-update"

# --- When it cannot -------------------------------------------------------
bare
stub pacman '[[ $1 == -T ]] && printf "gamescope\nsteam\n"; exit 1'
before=$(picture)
install
check "SES-10.2 missing packages are listed" has "$OUT" "sudo pacman -S gamescope steam"
check "SES-10.2 and nothing is changed" equal "$(picture)" "$before"
check "SES-10.3 it ends with an error" equal "$CODE" 1

broken() { # broken <what> <what makes a step fail>
    bare
    install
    echo 'changed' >>"$SOURCE/usr/bin/steamos-update"
    echo '#!/bin/bash' >"$SOURCE/usr/bin/a-new-one"
    before=$(picture)
    eval "$2"
    install
    check "SES-10.3 $1: it ends with an error" equal "$CODE" 1
    check "SES-10.3 $1: it says so" has "$OUT" "Stopped:"
    chmod -R u+w "$BOX/usr"
    check "SES-10.3 $1: the version before is back" equal "$(picture)" "$before"
}
broken "a step of systemd fails" 'stub systemctl "[[ \$1 != daemon-reload ]]"'
broken "a copy fails" 'stub install "[[ \$* == *steamos-session-select* ]] && exit 1; exec /usr/bin/install \"\$@\""'
broken "it is interrupted" 'stub mv "[[ \$* == *steamos-session-select* ]] && { kill -TERM \$PPID; sleep 0.2; }; exec /usr/bin/mv \"\$@\""'
bare
before=$(picture)
stub install '[[ $* == *steamos-session-select* ]] && exit 1; exec /usr/bin/install "$@"'
install
check "SES-10.3 a first install that fails leaves nothing" equal "$(picture)" "$before"
bare
mv "$SOURCE/usr" "$BOX/elsewhere"
install
check "with only the script, it says what to download" has "$OUT" "Download the whole repository"

bare
install
before=$(picture)
rm -r "${SOURCE:?}/etc"
install
check "ERR-012 a download without etc is refused" has "$CODE $OUT" "1 Files are missing next to the installer"
check "ERR-012 and nothing is changed" equal "$(picture)" "$before"
cp -R "$REPO/etc" "$SOURCE/"
stub find 'PATH=/usr/bin find "$@"; exit 1'
install
check "ERR-012 a download that cannot all be read is refused" has "$CODE $OUT" "1 Stopped: the files next to the installer cannot all be read"
check "ERR-012 and changes nothing either" equal "$(picture)" "$before"
rm "$BOX/stubs/find"
touch "$SOURCE/usr/bin/"$'a\033[2Jb'
install
check "SEC-011 a refused name is told without its codes" has "$OUT" 'cannot be used'
check "SEC-011 and no code reaches the terminal" lacks "$OUT" $'\033'
rm "$SOURCE/usr/bin/"*$'\033'*
stub pacman 'exit 1'
install
check "ERR-014 a pacman that fails is told" has "$OUT" "pacman cannot say which packages there are"
run "$SOURCE/installer.sh" --help
check "ERR-018 a word it does not know installs nothing" has "$CODE $OUT" "1 This installs or updates the Steam session, and takes no options"
run "$SOURCE/uninstaller.sh" --purge more
check "ERR-018 nor does the uninstaller take two" has "$CODE $OUT" "1 Say nothing, or --purge"
check "ERR-018 and nothing is changed" equal "$(picture)" "$before"

broken "ERR-017 it ends by a mistake of ours" 'sed -i "s/^systemctl daemon-reload || fail.*/echo \"Stopped: \$no_such_value\"/" "$SOURCE/installer.sh"; stub systemctl "echo Stopped:"'
# Killed outright, so that nothing is undone, and then run again.
bare
before=$(picture)
stub mv '[[ $* == *steamos-session-select* ]] && { kill -KILL $PPID; sleep 0.2; }; exec /usr/bin/mv "$@"'
install
rm "$BOX/stubs/mv"
install
check "ERR-016 after a power cut, a second run installs" equal "$CODE" 0
remove
check "ERR-016 and removing leaves none of its folders" equal "$(picture)" "$before"
bare
install
before=$(picture)
mkdir "$STATE.back" && echo old >"$STATE.back/installed"
stub systemctl '[[ $1 != daemon-reload ]]'
install
check "ERR-016 a copy that an undo left does not get in the way" equal "$(picture)" "$before"
bare
mkdir -p "$HOME/.config/steam-session" && : >"$HOME/.config/steam-session/settings.conf"
install
check "ERR-015 an empty settings file is made again" grep -q '^SCREEN=' "$HOME/.config/steam-session/settings.conf"
bare
install
echo '# my change' >>"$BOX/usr/bin/steamos-update"
stub cp 'exit 1'
remove
check "ERR-011 a changed script that cannot be copied is left" grep -q 'my change' "$BOX/usr/bin/steamos-update"
check "ERR-011 and it says so" has "$OUT" "You had changed /usr/bin/steamos-update, and it could not be copied"
check "ERR-011 and ends with an error" equal "$CODE" 1
PATH=$REAL_PATH

broken "ERR-004 a late step fails" 'rm "$HOME/.config/steam-session/settings.conf"; chmod 500 "$HOME/.config/steam-session"'
chmod 700 "$HOME/.config/steam-session"
bare
before=$(picture)
mkdir -p "$HOME/.config/steam-session" && chmod 500 "$HOME/.config/steam-session"
install
chmod 700 "$HOME/.config/steam-session"
check "ERR-004 a first install that fails late leaves nothing" equal "$(picture)" "$before"
broken "ERR-001 its own state cannot be copied" 'stub cp "[[ \$* == *steam-session\ *undo* || \$* == *steam-session\ */state ]] && exit 1; exec /usr/bin/cp \"\$@\""'
check "ERR-001 the list of files is still there" test -s "$STATE/installed"

# A version with fewer files than the one before.
bare
stub pacman '[[ $1 == -T ]] && exit 0; [[ $1 == -Qo && $2 == /usr/bin/steamos-update ]]'
echo theirs >"$BOX/usr/bin/steamos-update"
install
echo '# my change' >>"$BOX/usr/bin/steamos-select-branch"
rm "$SOURCE/usr/bin/steamos-update" "$SOURCE/usr/bin/steamos-select-branch"
install
check "MOD-001 their file comes back when a version drops ours" equal "$(<"$BOX/usr/bin/steamos-update")" theirs
check "MOD-001 a dropped script I changed is kept aside" grep -q 'my change' "$STATE/kept/usr/bin/steamos-select-branch"
check "MOD-001 and removed" test ! -e "$BOX/usr/bin/steamos-select-branch"
remove
check "MOD-001 their file stays when we go" equal "$(<"$BOX/usr/bin/steamos-update")" theirs

# A power cut in the middle: the list is there, and only some of the files.
bare
before=$(picture)
install
rm "$BOX/usr/bin/steamos-update" "$BOX/usr/lib/steam-session/setup.sh"
remove
check "SES-11.5 it removes half an install" equal "$(picture)" "$before"
bare
install
mkdir -p "$BOX/usr/bin" && echo precious >"$BOX/precious"
printf '%064d  ../precious\n%064d  usr/bin/../../precious\n%064d  \n' 0 0 0 >>"$STATE/installed"
remove
check "a wrong line in the list removes nothing" test -s "$BOX/precious"
check "and is named" has "$OUT" "Skipped a line"
check "ERR-003 and the rest is still removed" equal "$CODE" 0
check "ERR-003 so nothing of ours is left" test ! -e "$BOX/usr/bin/gamescope-session" -a ! -e "$STATE/installed"
bare
echo theirs >"$BOX/usr/bin/a"
install
mkdir -p "$STATE/backup/usr/bin" && echo theirs >"$STATE/backup/usr/bin/x"
: >"$STATE/installed"
remove
check "ERR-002 an empty list removes nothing, and says so" has "$OUT" "is empty, so nothing was removed"
check "ERR-002 the backups are still there" test -s "$STATE/backup/usr/bin/x"
check "not as root and with no test folder, it asks for sudo" has "$(env -u STEAM_SESSION_ROOT "$REPO/uninstaller.sh" 2>&1)" "Run it with: sudo"

# --- The check ------------------------------------------------------------
bare
install
before=$(cd "$BOX" && find . -path ./home/tester/called -prune -o -type f -printf '%p %T@\n' | sort)
verify
check "SES-09.1 all is well" equal "$CODE" 0
for part in "Gamescope and Steam" "Graphics driver" "Screen settings" "Login manager" "Installed files" "What Steam looks for"; do
    check "SES-09.1 it checks: $part" has "$OUT" "OK $part"
done
check "SES-09.3 it changes nothing" equal "$(cd "$BOX" && find . -path ./home/tester/called -prune -o -type f -printf '%p %T@\n' | sort)" "$before"
faulty() { # faulty <what> <how it breaks> <what it says>
    bare
    install
    eval "$2"
    verify
    check "SES-09 $1 is found" has "$OUT" "$3"
    check "SES-09 $1 ends with 1" equal "$CODE" 1
}
faulty "a driver that does not load" 'stub ldd "echo \"libdisplay-info.so.3 => not found\""' "missing file: libdisplay-info.so.3"
faulty "a driver file that is damaged" 'stub ldd "echo \"not a dynamic executable\" >&2; exit 1"' "libvulkan_radeon.so is damaged"
faulty "a bad setting" 'echo WIDTH=big >>"$HOME/.config/steam-session/settings.conf"' 'WIDTH in the settings is "big"'
faulty "codes in a setting" 'printf "SCREEN=\\033[2Jfake\\n" >>"$HOME/.config/steam-session/settings.conf"' "SCREEN in the settings is"
check "SEC-003 and its codes do not reach the terminal" lacks "$OUT" $'\033'
faulty "a new helper" 'echo steamos-polkit-helpers/steamos-new-thing >>"$HOME/.local/share/Steam/ubuntu12_32/steamui.so"' "/usr/bin/steamos-polkit-helpers/steamos-new-thing, and it is not there"
bare
install
mkdir -p "$HOME/.local/share/Steam/package"
echo steamos-polkit-helpers/steamos-packed >"$HOME/.local/share/Steam/package/update.zip"
verify
check "PERF-006 Steam's downloads are not searched" equal "$CODE" 0
faulty "a renamed switch" 'echo holo-session-select >"$HOME/.local/share/Steam/ubuntu12_32/steamui.so"' "no longer names steamos-session-select"
bare
install
mkdir -p "$HOME/.local/state/steam-session" && echo "2026-12-24 The login screen will ask" >"$HOME/.local/state/steam-session/last-switch-failed"
verify
check "ERR-005 a switch that was refused is told" has "$OUT" "The last Return to Gaming Mode needed a password"
stub getcap 'echo'
verify
check "TEST-003 the check tells when the copy lacks its permission" has "$OUT" "runs at normal priority"
rm "$BOX/usr/lib/steam-session/gamescope"
verify
check "SES-05.5 the check tells when the copy is gone" has "$OUT" "runs at normal priority"
check "which is no error" equal "$CODE" 0
faulty "a login manager with no link" 'rm "$LINK"' "zz-steam-session.conf is missing"
faulty "a missing file" 'rm "$BOX/usr/bin/steamos-update"' "/usr/bin/steamos-update is missing"
faulty "two changed files" 'echo x | tee -a "$BOX/usr/bin/steamos-update" >>"$BOX/usr/bin/steam-session-return"' "/usr/bin/steamos-update was changed since it was installed. The installer puts it right. WRONG Installed files: /usr/bin/steam-session-return was changed"
faulty "a changed file" 'echo x >>"$BOX/usr/bin/steamos-update"' "/usr/bin/steamos-update was changed"
faulty "another login screen" 'stub systemctl "echo sddm.service"' "not Plasma Login Manager"
faulty "a login left behind" 'echo "[Autologin]" >"$LOGIN"' "without a password was left behind"
faulty "a login at the start" 'echo "User=ken" >"$BOX/etc/plasmalogin.conf"' "/etc/plasmalogin.conf logs someone in"
faulty "a restart that is due" 'echo $(($(date +%s) + 9999)) >"$STATE/first-install"' "Restart the computer once"

finish
