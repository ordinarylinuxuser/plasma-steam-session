# The walk on the host

What only the real computer can show, for the owner to try after installing. Each line names the story it proves.

## Install

```bash
git clone https://github.com/ordinarylinuxuser/plasma-steam-session.git ~/steam-session
```

```bash
sudo ~/steam-session/installer.sh
```

Then restart the computer. `steam-session-check` should say that everything is there.

**If something goes wrong.** Plasma is still on the login screen, as before. If the login screen itself does not come, press `Ctrl+Alt+F3`, log in, run `sudo ~/steam-session/uninstaller.sh`, and restart.

## Try each

| # | Do this | It should | Story |
| --- | --- | --- | --- |
| 1 | Restart, and pick Steam (Gamescope) | Ask for the password, then open Steam on DP-2 at 4K | SES-01, SES-04 |
| 2 | Choose Switch to Desktop in Steam | Open Plasma, with no password | SES-02 |
| 3 | Log out of Plasma the normal way | Show the login screen, and ask for the password | SES-02 |
| 4 | Log in to Plasma, open a text editor with unsaved text, and click Return to Gaming Mode. Cancel when asked. | Stay in Plasma | SES-03 |
| 5 | Log out the normal way | Ask for the password | SES-03 |
| 6 | Log in to Plasma, and click Return to Gaming Mode | Open Steam, with no password | SES-03 |
| 7 | Choose Restart in Steam's power menu | Restart, and ask for the password | SES-01 |
| 8 | Turn on HDR and variable refresh rate in Steam's display settings, and start a game that has HDR | Show HDR. Both stay on after the next start. | SES-05 |
| 9 | Use the performance overlay and the keyboard's volume keys in a game | Show the overlay and the volume | SES-06 |
| 10 | Look at Steam's clock and its system update page | Show the right time, and no updates | SES-07 |
| 11 | Put `WIDTH=9999` in `~/.config/steam-session/settings.conf`, and start the session | Say what is wrong on the screen. A key, or 30 seconds, goes back to the login screen. | SES-08 |
| 12 | Start the Steam session, then look in the newest log in `~/.local/state/steam-session/` | Hold no line with `No CAP_SYS_NICE` | SES-05 |
| 13 | In Plasma, with Steam closed, run `python3 -m http.server 8080 --bind 127.0.0.1` in one terminal and `steam-session-check` in another. Then stop the first with `Ctrl+C`. | Say that python3 uses port 8080, which Steam needs | SES-12 |
| 14 | Play for more than a minute, go to the desktop, and run `ls ~/.local/state/steam-session/` | List `gamescope.before` | SES-13 |
| 15 | On the desktop, add a wrong line with `echo oops >> ~/.config/steam-session/settings.conf`, then reinstall a small package with `sudo pacman -S xdg-user-dirs` | Show a notice from Plasma that names the line. Take the line out again after. | SES-14 |

The owner tried 1 to 12 on 2026-12-24, and 13 to 15 on 2026-12-26. All work.

After number 11, put `WIDTH=3840` back. If the screen stays dark, `Ctrl+Alt+F3` gives a text login. For anything that differs, keep the newest file in `~/.local/state/steam-session/`, and what `steam-session-check` says.
