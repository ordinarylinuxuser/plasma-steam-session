# Session architecture

How the Steam session is built, for whoever changes it. It follows D-SES-010: small Bash scripts of our own, and no new package.

## Layout

The folders `usr/` and `etc/` hold every file as it is installed, so the repo is the list of what goes on the host.

| File | What it does | Runs as |
| --- | --- | --- |
| `usr/bin/gamescope-session` | Starts the session: checks, settings, log, Gamescope, and the switch at its end | The owner |
| `usr/lib/steam-session/setup.sh` | What the session and the check share: settings, checks, and paths | The owner |
| `usr/lib/steam-session/files.sh` | What the installer and the uninstaller share: which files are ours, and removing them safely | Root |
| `usr/lib/steam-session/paths.sh` | The places that more than one script needs | Not run |
| `usr/lib/steam-session/settings.default` | The first settings file | Not run |
| `usr/lib/steam-session/login-once` | Allows one login, and takes it away | Root |
| `usr/lib/systemd/system/steam-session-login.service` | Runs `login-once` for as long as the login is allowed | Root |
| `usr/lib/steam-session/fast-gamescope` | Makes the session's own copy of Gamescope, with the permission to run at a higher priority | Root |
| `etc/pacman.d/hooks/steam-session-gamescope.hook` | Has pacman renew that copy after each change to Gamescope | Root |
| `etc/pacman.d/hooks/steam-session-notice.hook` | Has pacman mark each update | Root |
| `usr/lib/systemd/user/`, three files | Have Plasma wait for that mark, and look for it at login | The owner |
| `usr/lib/steam-session/update-notice` | Runs the check after an update, and shows a notice | The owner |
| `usr/bin/steamos-session-select` | Steam calls it for Switch to Desktop | The owner |
| `usr/bin/steam-session-return` | The Return to Gaming Mode icon calls it | The owner |
| `usr/bin/steam-session-check` | Checks the setup, SES-09 | The owner |
| `usr/bin/steamos-*`, `usr/bin/jupiter-biosupdate` | What Steam asks of SteamOS, answered for Arch | The owner |
| `installer.sh`, `uninstaller.sh` | Put the files in place, and take them away | Root |

## Starting

1. The login screen runs `gamescope-session`, from `steam.desktop`.
2. It opens a log, reads the settings, and runs the checks in `setup.sh`.
3. When a check fails, it writes the reason to the text screen the login manager gave it, waits, and ends.
4. Otherwise it runs Gamescope, with Steam inside, and the output goes to the log.

- **It always ends with 0.** The login manager takes a 1 for a wrong password, and never comes back.
- **Graphics check.** It reads the Vulkan driver's file and asks `ldd` which of its libraries are missing. That needs no extra package, and names the file.
- **Screen check.** The kernel lists each screen and its sizes under `/sys/class/drm`. With the chosen one unplugged, the fixed size is dropped, and Gamescope picks another screen.

## Going back after a bad update

The session keeps a copy of the last Gamescope that ran for more than a minute, in the owner's own folder. So no part of it runs as root.

- **When.** A new Gamescope that crashes in its first minute offers the old one. The message waits for `G`.
- **Until.** The choice holds the checksum of the one that crashed. Once Arch's Gamescope is another one, the choice is over.
- **What it cannot do.** The old one runs with today's libraries and at normal priority. It does not help when Mesa is what broke.

## The notice after an update

pacman only touches a file. Plasma's own systemd sees that, and runs the check as the owner. So an update never waits for the check, and the check never runs as root.

- **Any package counts.** What broke the driver on 24 December was a library, while Mesa was held back.
- **At login too.** An update from a text screen, or from another desktop, is checked when Plasma starts next.
- **Once.** The same problems are told once, so something the owner leaves as it is does not nag.

## Switching

Plasma Login Manager reads its settings again each time a session ends. A switch uses that moment, by D-SES-011.

```mermaid
sequenceDiagram
  participant steam as Steam
  participant session as gamescope-session
  participant helper as login-once, root
  participant service as steam-session-login.service, root
  participant login as Login manager
  steam->>session: leaves a note, and closes
  session->>helper: allow one login to Plasma
  helper->>service: starts it, and waits until the login is allowed
  session->>login: ends
  login->>login: reads the settings, opens Plasma
  service->>login: clears the settings
```

- **To the desktop.** Steam calls `steamos-session-select`, which leaves a note and closes Steam. The session finds the note after Gamescope has ended.
- **To Steam.** The icon leaves a note and asks Plasma to log out. Plasma runs our script in `etc/xdg/plasma-workspace/shutdown/` only once nothing can cancel the logout any more. A cancelled logout removes the note, and so does one that takes over 10 minutes.
- **One owner.** Only `steam-session-login.service` writes the login. It clears it as soon as the new session is there, after 60 seconds, or when it is killed. Whoever asked can do nothing to make it last longer.
- **In memory.** The login manager reads a link in `/etc`, and the login itself is in `/run`. A restart or a power cut always empties it.
- **An empty file must exist.** The login manager lists its settings files once, at its start. So the first install needs a restart of the computer.

## Outside things

| Needs | Used for | Stand-in for the tests |
| --- | --- | --- |
| Gamescope, Steam, and MangoHud | The session | Small scripts that record how they were called |
| Plasma Login Manager | Switching | A folder in place of `/etc`, and its code, read for 6.8.4 |
| Plasma's logout | The way back | A script in place of `busctl` |
| `/sys/class/drm` and the Vulkan files | The checks | A folder laid out the same |

What no stand-in can show, such as HDR on the screen, the owner walks on the host.

## Tests

`tests/*.test.sh` run each script against a throwaway folder in place of `/`, named by `STEAM_SESSION_ROOT`. They need no root. `npx wf check` runs them.

## Installing

1. The installer checks the packages, and stops with nothing changed when one is missing.
2. It copies aside whatever it is about to replace.
3. It writes the list of its files first, then each file beside its place, and moves it there whole.
4. When a step fails, or it is interrupted, it puts everything back and ends with an error.

- **Three kinds of files there before.** A file of ours is replaced. A script from the original project is kept aside, and does not come back. Anything else is backed up, and the uninstaller puts it back.
- **Removals.** Only a path under `usr/` or `etc/` that is in the list can be removed, and an empty name stops the script.
