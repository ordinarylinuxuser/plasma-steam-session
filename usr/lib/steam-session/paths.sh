# shellcheck shell=bash
# The places that more than one script needs, once. Sourced, not run. Each is
# without the leading /, since the tests use a folder in its place.
# shellcheck disable=SC2034 # Read by the scripts that source this file.

# Arch's Gamescope, and the session's own copy of it, made by fast-gamescope.
ARCH_GAMESCOPE=usr/bin/gamescope
FAST_GAMESCOPE=usr/lib/steam-session/gamescope
# What a file is called while it is being put in place.
UNFINISHED=steam-session-new
# What the installer keeps, and in it, what pacman touches after each update.
STATE_FOLDER=var/lib/steam-session
UPDATED=$STATE_FOLDER/updated
# In the owner's home: the logs, and with them what the session remembers.
LOG_FOLDER=.local/state/steam-session
# The last Gamescope that ran well here, which the session keeps for a bad update.
OLD_GAMESCOPE=$LOG_FOLDER/gamescope.before
# Says to use it, by the checksum of the Gamescope from Arch that crashed.
USE_OLD=$LOG_FOLDER/use-gamescope-before
# When the update was that was checked last, and below it, what was wrong then.
UPDATE_CHECKED=$LOG_FOLDER/update-checked
# Why the last Return to Gaming Mode needed a password.
SWITCH_FAILED=$LOG_FOLDER/last-switch-failed
# In the folder systemd makes for each person who is logged in: the note for a switch.
SWITCH_NOTE=steam-session-next
# The login manager reads the one allowed login through this link. What it points to
# is in memory, so a login never outlasts a restart. login-once names both itself.
LOGIN_LINK=etc/plasmalogin.conf.d/zz-steam-session.conf
LOGIN_FILE=run/steam-session/login.conf
