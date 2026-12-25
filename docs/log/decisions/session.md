# session decisions

Decisions in session that are in force, newest on top. Cite one by its ID, and find it with `wf doc:find <ID>`. Add one with `wf decision add session`.

| ID | Date | Decision | Why | Status |
| --- | --- | --- | --- | --- |
| D-SES-014 | 2026-12-26 | Next come three features: naming what blocks Decky, going back after a bad Gamescope, and a notice after a bad update. | The owner picked them from the research of 2026-12-26. Each answers a problem this host had. | active |
| D-SES-013 | 2026-12-26 | The repository is called plasma-steam-session. The installed files keep the name steam-session. | The owner chose it on 2026-12-26. It says what it is, since little of the original guide is left. | active |
| D-SES-012 | 2026-12-24 | The session runs its own copy of Gamescope at a higher priority, renewed after each Arch update. Arch's own Gamescope stays as it is. | Valve does it for smoothness. On Arch's own file it breaks the overlay and controllers for games that use Gamescope on the desktop. | active |
| D-SES-011 | 2026-12-24 | A switch allows one login with no password, written only as the old session ends, and cleared once the new one starts. | The login manager reads its settings at that moment. Clearing after 60 seconds and at each start keeps the password otherwise. | active |
| D-SES-010 | 2026-12-24 | The session is rebuilt as our own small Bash scripts, with no new package. | CachyOS's session needs packages Arch lacks and parts taken out. The ChimeraOS one has no support for Plasma Login Manager. | active |
| D-SES-009 | 2026-12-24 | The helper scripts keep Valve's old steamos- names, plus the missing steamos-select-branch wrapper. | The Steam beta on the host looks for those names, and for one holo- name that is not for a desktop computer. | active |
| D-SES-008 | 2026-12-24 | The session stories SES-01 to SES-11 are approved, with the setup check in SES-09. | The owner approved them on 2026-12-24. Step 2 has no work, since Steam draws every screen. | active |
| D-SES-007 | 2026-12-24 | Steam never updates Arch or changes the time zone. It shows the computer's own time zone. | Arch updates can need decisions. The owner only needs the right time shown. | active |
| D-SES-006 | 2026-12-24 | When the session cannot start, it says why, saves a log, and goes to the login screen. | The Mesa fault of 2026-12-24 gave no reason on screen. | active |
| D-SES-005 | 2026-12-24 | HDR, variable refresh rate, the performance overlay, and volume keys must work in the session. | The owner picked these. TV control, drives, the on-screen keyboard, and colour settings were left out. | active |
| D-SES-004 | 2026-12-24 | The session uses DP-2 at 4K and 120 Hz, from a settings file that updates never overwrite. | It is what works today, and the installer loses it now. | active |
| D-SES-003 | 2026-12-24 | Switch to Desktop opens Plasma directly, and an icon in Plasma opens the Steam session. Neither asks for a password. | Quick switching at the desk matters most. The owner accepts that anyone at an open session can switch. | active |
| D-SES-002 | 2026-12-24 | The computer always starts at the login screen, with a password. | The owner wants it locked at each start, whatever switching does. | active |
| D-SES-001 | 2026-12-24 | This repo supports only the owner's setup: Arch, an AMD graphics card, Plasma, and Plasma Login Manager. | It is tailored to the owner, and that is the only setup that can be tested. | active |
