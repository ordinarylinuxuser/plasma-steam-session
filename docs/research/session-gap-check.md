# Session gap check, 2026-12-24

What in this repo is out of date or missing, for the owner's host. It is research for the session area's stories, not a decision.

## How it was checked

- **Tested.** The installer, uninstaller, and helper scripts ran in a throwaway sandbox on the work computer. Nothing ran on the host.
- **Compared.** Our session was read side by side with these, as they stood on 2026-12-24:
  - Valve's own session, [mirrored from SteamOS](https://github.com/1Naim/gamescope-session-steamos) up to its 2026-11-09 sync.
  - [CachyOS's session](https://github.com/CachyOS/gamescope-session), which supports Plasma Login Manager, the host's login manager.
  - Valve's [helper scripts](https://github.com/evlaV/jupiter-hw-support) and [Gamescope 3.17.4](https://github.com/ValveSoftware/gamescope/tree/3.17.4), the host's version.
- **Host facts.** Arch, RX 9070 XT, Plasma with Plasma Login Manager, screens on DP-2 and HDMI-A-1, the Steam beta. They come from the owner and the report of 2026-12-24.

## In short

- **The core still works.** `gamescope -e -- steam -steamdeck -steamos3` starts a session, and `-steamos3` is still what makes Switch to Desktop call our script.
- **The installer is the biggest risk.** It overwrites the owner's display settings, and says it worked when it did not.
- **Valve moved on.** Its helper scripts have new names, and its session now runs as systemd services.
- **The Steam beta still uses the old names.** So the scripts keep them. See [What the host showed](#what-the-host-showed).

## Gaps that matter most

| Gap | What happens | How we know |
| --- | --- | --- |
| G-1 Settings are lost | The installer replaces `gamescope-session`, so `-O DP-2 -r 120 -W 3840 -H 2160` is gone. There is no settings file. | Tested |
| G-2 False success | With one file missing, the installer prints errors, and still exits 0. | Tested |
| G-3 No care for others' files | A `gamescope-session` from another package is overwritten with no backup, then deleted by the uninstaller. | Tested |
| G-4 Only runs in its own folder | From elsewhere it fails, and leaves an empty `steamos-polkit-helpers` folder behind. | Tested |
| G-5 Switch to Desktop stops at the login screen | Our script only quits Steam. Valve and CachyOS go straight to the desktop, and have a way back. | Compared |
| G-6 A crash is silent | The session drops to the login screen with no message and no log of its own. The Mesa fault took a text console to find. | Compared, and seen on the host |
| G-7 Old helper names | Valve moved the helpers to `holo-polkit-helpers/holo-*` in January 2026, with aliases for the old names. We have only the old ones. | Compared |

- **G-5, on this login manager.** CachyOS writes the next session into `/etc/plasmalogin.conf.d/zz-steamos-autologin.conf`.
  - Plasma Login Manager lists that folder once, at start, so the file must exist before then.
  - The login manager reads its settings again each time a session ends, in [`Seat.cpp`](https://invent.kde.org/plasma/plasma-login-manager/-/blob/v6.8.4/src/daemon/Seat.cpp) of 6.8.4.
  - So a switch can allow one login with no password and then take it away, while a start of the computer still asks for it. Read in the code, not tested.
- **G-7, in other reports.** An August 2026 SteamOS log still shows Steam calling `steamos-set-timezone`. CachyOS found in May that `steamos-select-branch` was still in use.

## Smaller gaps

| Gap | What happens | How we know |
| --- | --- | --- |
| G-8 Low priority for Gamescope | The host logs `No CAP_SYS_NICE ... Performance will be affected`. Valve's package grants it on each install; Arch's does not. | Seen on the host |
| G-9 Steam options | Valve also passes `-gamepadui -steampal`. We pass neither. | Compared |
| G-10 Steam features not announced | See [Settings we do not pass](#settings-we-do-not-pass). | Compared |
| G-11 Time zone is ignored | Picking one in Steam reports success and changes nothing. | Tested |
| G-12 Update channel is nonsense | Steam asks for the channel's name and gets the sentence "Not applicable for this OS". | Tested |
| G-13 Helper arguments are dropped | The two wrappers pass on their own path, not what Steam asked. Harmless while the scripts ignore it. | Read in the code |
| G-14 One update question is answered wrong | For `--supports-duplicate-detection` ChimeraOS returns 0, and we return 7. CachyOS returns 7 too, so it is likely harmless. | Tested |
| G-15 Resolution file's folder | We name `~/.config/gamescope/modes.cfg` but never make the folder. Valve does. The host has it already. | Tested |
| G-16 Not a full desktop session | Services that wait for a graphical session, such as file pickers, are not set up for it. Valve runs it all under systemd. | Compared |
| G-17 Wrong name in the README | It says to pick "SteamOS mode (Gamescope)". The login screen shows "Steam (Gamescope)". | Read in the code |
| G-18 No tests | Nothing checks the installer or the scripts, beyond `shellcheck`. | Read in the code |

- **Tidying.** Five scripts have no newline at the end, `steam.desktop` has a deprecated `Encoding` line, and the installer calls `sudo` though it is root already.
- **Still right.** `jupiter-biosupdate` and `steamos-update` do what a computer that is not a Steam Deck needs.

## Settings we do not pass

Gamescope 3.17.4 already tells Steam about HDR, variable refresh, tearing, scaling, and the performance overlay. These are the ones Valve adds that could matter on a desktop computer:

| Setting | What it is for |
| --- | --- |
| `STEAM_ENABLE_VOLUME_HANDLER` | Volume keys, handled by Steam |
| `STEAM_ENABLE_CEC` | Turning a TV on and off over HDMI. CachyOS turns it off. |
| `STEAM_GAMESCOPE_COLOR_MANAGED`, `STEAM_GAMESCOPE_VIRTUAL_WHITE` | Colour settings in Steam |
| `STEAM_DISABLE_AUDIO_DEVICE_SWITCHING` | Leaves the choice of speaker to the system |
| `STEAM_ALLOW_DRIVE_UNMOUNT`, `STEAM_ALLOW_DRIVE_ADOPT` | Ejecting and formatting drives. Formatting needs a helper we lack. |
| `QT_IM_MODULE`, `GTK_IM_MODULE` | Steam's on-screen keyboard in other apps. Needs a Steam module Arch does not package. |
| `ENABLE_GAMESCOPE_WSI` | HDR and frame limits inside games |
| `--xwayland-count 2` | Keeps Steam and games apart. One user [got stuck at 1080p](https://github.com/shahnawazshahin/steam-using-gamescope-guide/issues/70) with it, so test it. |

## What not to copy from Valve

- **Deleting games.** With under 500 MB free, Valve's session deletes installed games, oldest first.
- **Resetting Steam.** After three short sessions it moves `~/.steam` aside and unpacks Steam again. CachyOS had to stop this firing on session switches.
- **Steam Deck settings.** The 1280x800 size, fan control, and refresh limits are for its own screen and hardware.

## Steam beta, and other news

- **Beta and `-steamos3`.** A Steam beta user [reports](https://github.com/ValveSoftware/steam-for-linux/issues/14010) that `-steamos3` moves them off the beta. On the host it moves to the Steam Deck's beta instead, which is still a beta.
- **Shortcuts with `sudo` fail.** Since the 11 November client, [library shortcuts cannot use `sudo`](https://github.com/ValveSoftware/steam-for-linux/issues/13953). A "go to desktop" shortcut must not rely on it.
- **23 December beta.** It fixes a crash in HDR games on some screens.

## What the host showed

The owner ran a read-only report on 2026-12-24.

- **G-7 has no effect today.** The Steam beta looks for the old `steamos-polkit-helpers/steamos-*` names. Its one new name, `holo-realtek-firmware-toggles`, is not for a desktop computer.
- **G-19 A wrapper is missing.** Steam looks for `steamos-polkit-helpers/steamos-select-branch`. We install only `steamos-select-branch`.
- **The time zone helper looks unused.** Steam names no `steamos-set-timezone` any more. It asks Valve's SteamOS Manager service instead, which the host does not run.
- **The session stays on a beta.** Steam's `package/beta` says `steamdeck_publicbeta`, both after the Steam session and after the desktop. So both run the same client.
- **Screens.** DP-2 does HDR, variable refresh rate, and up to 144 Hz at 4K. HDMI-A-1 does HDR, and no variable refresh rate.
- **Login manager.** `/etc/plasmalogin.conf.d` does not exist yet, and no login without a password is set.

## Which story closes which gap

| Gaps | Story |
| --- | --- |
| G-1 | SES-04, SES-10 |
| G-2, G-3, G-4 | SES-10, SES-11 |
| G-5 | SES-02, SES-03 |
| G-6 | SES-08 |
| G-7, G-14, G-19 | SES-07, SES-09 |
| G-11, G-12 | SES-07 |
| G-17 | SES-01 |
| G-18 | Every story, since its acceptance lines are its tests |

- **Left to Step 3.** G-8, G-9, G-10, G-13, G-15, and G-16 are about how it is built, not what the owner sees.

## Ways to go, for Step 3

None is chosen. The stories come first.

- **Keep these scripts, and mend them.** Small and easy to follow. We write session switching and logging ourselves.
- **Follow CachyOS's session.** It already handles Plasma Login Manager and most gaps above. It is bigger, and expects packages Arch does not have.
- **Use the AUR's ChimeraOS session.** Little to maintain. It was last updated in February 2026, and has no Plasma Login Manager support in the scripts read here.
