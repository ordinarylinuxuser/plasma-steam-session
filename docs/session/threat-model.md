# Threat model

What the session protects, who could attack it, and where. A security review starts here. The rules that follow from it are the `SEC-` rules in [code-standards.md](../workflow/code-standards.md).

## What we protect

| Asset | Where it is | The worst outcome |
| --- | --- | --- |
| The password at the login screen | `/etc/plasmalogin.conf.d/zz-steam-session.conf` | Anyone at the computer gets into the owner's desktop |
| Root on the host | `login-once`, `installer.sh`, `uninstaller.sh` | A program of the owner's gains full control |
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
| The owner to root, through `login-once` | One word, `plasma` or `steam` | Only those words work. The user is the one `pkexec` names, never one passed in. It works only from an active session at the computer. | SEC-ACCESS, SEC-INJECT |
| The login screen to a session | The one allowed login | It is written only as a session ends. It is cleared on the new session, after 60 seconds, and at each start. | SEC-FAIL |
| The repo to the host, through the installer | Every file in `usr/` and `etc/` | They end up owned by root, and only root can change them. | SEC-SUPPLY |
| The settings file to the session | Text the owner or a game wrote | It is read as values and checked. It is never run as code. | SEC-PARSE, SEC-INJECT |

## Known gaps

- **An open session can switch.** Someone at an open Steam session can reach the desktop with Switch to Desktop. The owner chose this, in D-SES-003.
- **A program of the owner's can ask for a switch.** It gets one login to the same person's own desktop, whose files it can already read.
- **A minute's window.** If a switch dies after the old session ends, the login stays allowed for up to 60 seconds.
