# Threat model

What the session protects, who could attack it, and where. A security review starts here. The rules that follow from it are the `SEC-` rules in [code-standards.md](../workflow/code-standards.md).

## What we protect

| Asset | Where it is | The worst outcome |
| --- | --- | --- |
| The password at the login screen | `/run/steam-session/login.conf` | Anyone at the computer gets into the owner's desktop |
| Root on the host | `login-once`, `fast-gamescope` and its pacman hook, the hook that marks an update, `installer.sh`, `uninstaller.sh` | A program of the owner's gains full control |
| The owner's own files in `/usr` and `/etc` | The host | Lost, with no backup |
| Steam login details | The session's log | Someone who reads a shared log gets into the account |

## Who could attack it

| Who | What they control | What they want |
| --- | --- | --- |
| Someone at the computer | The keyboard, the power button, and an open session | The owner's desktop |
| A program running as the owner, such as a game | The owner's files, notes, and settings, and what it passes to `login-once` | Root, or another person's account |

## Where trust changes

| Boundary | What crosses | What must hold | Rules |
| --- | --- | --- | --- |
| The owner to root, through `login-once` | One word, `plasma` or `steam` | Only those words work, and only after `allow`. The user is the one `pkexec` names, never one passed in. It works only from an active session at the computer. | SEC-ACCESS, SEC-INJECT |
| The login screen to a session | The one allowed login | Only a systemd service writes it, and always clears it.<br>• Written only as a session ends<br>• Cleared on the new session, or after 60 seconds<br>• By systemd too, should the script hang<br>• In memory, so no restart keeps it | SEC-FAIL |
| The repo to the host, through the installer | Every file in `usr/` and `etc/` | They end up owned by root, and only root can change them. | SEC-SUPPLY |
| The settings file to the session | Text the owner or a game wrote | It is read as values and checked. It is never run as code. | SEC-PARSE, SEC-INJECT |

## Known gaps

- **An open session can switch.** Someone at an open Steam session can reach the desktop with Switch to Desktop. The owner chose this, in D-SES-003.
- **A program of the owner's can ask for a switch.** It gets one login to the same person's own desktop, whose files it can already read.
- **A minute's window.** If a switch dies after the old session ends, the login stays allowed for up to 60 seconds.
- **Anyone can run the copy of Gamescope.** It lets a program take more than its share of the processor and the graphics card, and nothing else. Valve gives the same permission.
- **The installer runs from the owner's folder.** A program of the owner's could change `~/steam-session`, and gain root when the owner next runs `sudo` there. The README says how to look first. The owner accepted this on 2026-12-27.
- **The login screen starts even when a left-over login cannot be cleared.** Refusing to start would lock the owner out. The case needs a crash and a full `/run` at once, a restart of the computer ends it, and `steam-session-check` tells of it. The owner accepted this on 2026-12-27.
- **The log hides the secrets it knows.** A login token in a form Steam has not printed before could get through. Look a log over before sharing it.
- **The workflow plugin is pinned to a tag.** A moved tag could run other code while someone works on this repo. It never reaches the host. The owner accepted this on 2026-12-24.
