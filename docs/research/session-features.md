# Features for the session, 2026-12-26

Quality-of-life ideas for the owner to choose from. It is research, not a decision.

## Where they come from

- **Other sessions.** [SteamOS](https://github.com/1Naim/gamescope-session-steamos), [CachyOS](https://github.com/CachyOS/gamescope-session), and [Bazzite](https://github.com/ublue-os/bazzite), read on 2026-12-26.
- **This host.** Its reports and logs of 2026-12-24: an RX 9070 XT, two screens, Decky Loader, and Docker containers.
- **What Steam asks.** The names Steam's files look for, in the [gap check](session-gap-check.md).

## Worth doing

| # | Feature | What it gives | Work | Needs |
| --- | --- | --- | --- | --- |
| F-1 | Find what blocks Decky | The setup check names the program on port 8080 or 1337, as SearXNG was | Small | Nothing |
| F-2 | Go back after a bad update | The session's copy of Gamescope keeps the version before. When the new one crashes at the start, it offers the old one. | Medium | Nothing |
| F-3 | Tell me after an update | pacman runs the setup check after an update of Mesa, Gamescope, or Steam, and Plasma shows a notice when something is wrong | Small | Nothing |
| F-4 | More than one screen setup | Named setups in the settings, such as desk and TV, picked by which screen is on | Medium | Nothing |
| F-5 | Quiet the desktop's work | Chosen services and containers stop while Steam runs, and start again after | Medium | A choice of what may stop |
| F-6 | Wake with the controller | A press on the controller's button wakes the computer from sleep | Small | A controller whose dongle can wake it, to be tested |

- **F-2, why.** An Arch update is what broke this session on 24 December. It would help with a bad Gamescope, and not with a bad Mesa.
- **F-5, why.** The host runs Docker containers all the time. Each one uses memory, and some the processor, while a game runs.

## Worth trying first

| # | Feature | What it gives | Why to be careful |
| --- | --- | --- | --- |
| F-7 | Keep graphics memory for the game | Other programs give way when the card's memory is full. Bazzite ships it, as `dmemcg-booster`, and the Arch kernel supports it. | It is an AUR package. [One user reports](https://github.com/dirtymalonepost-cmd/Vram-Management-fix) that it causes stutter. |
| F-8 | Performance profiles in Steam's quick menu | Graphics power and clock limits from the controller | It needs Valve's SteamOS Manager, which Arch does not have, and which expects another login manager. LACT, in Arch, does it from the desktop. |
| F-9 | Recover from a graphics crash | The game is closed, and the session comes back, with no restart of the computer. Bazzite does it. | It closes programs by force, as root. |
| F-10 | Sleep that works | Pausing a game, sleeping, and going on | Nobody has tried it on this host yet. If it works today, nothing is needed. |

## Left out before, and still possible

The owner left these out in D-SES-005 and D-SES-007: TV control over HDMI, ejecting and formatting drives, the on-screen keyboard in other apps, Steam's colour settings, and updating Arch from Steam.

## Not worth it here

- **Another processor scheduler, or GameMode.** Easy to add, and hard to show a gain on a fast desktop computer.
- **Bazzite's memory settings.** They are made for handhelds with little memory.
- **A Plasma desktop inside Steam.** The host has a Nested Desktop shortcut already.
