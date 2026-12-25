# session user stories

The session area's stories, `SES-`, in the shape [writing-docs.md](../workflow/writing-docs.md#story-shape) gives. Step 1 writes them; each one's acceptance lines are its test.

The user is the owner: one person, gaming at a desk, on the setup in D-SES-001. "The Steam session" is the full-screen Steam picked at the login screen.

## Starting and switching

### SES-01. Start from the login screen

As the owner, I want to log in to the Steam session with my password, so that my computer is locked each time it starts.

Acceptance:

- After the computer starts or restarts, the login screen shows and asks for a password, whatever was used last. Risk: high (privacy)
- Picking the Steam session and typing the password opens Steam full screen.
- The session has the same name on the login screen and in the README.
- Steam in the session is the same beta version as Steam on the desktop.
- Restart and Shut Down in Steam's power menu do what they say.

### SES-02. Switch to the desktop

As the owner, I want Switch to Desktop to open Plasma directly, so that I can go from a game to other work without logging in again.

Acceptance:

- Switch to Desktop in Steam opens Plasma, with no login screen and no password.
- It allows that one login only. The next time I log out, the login screen asks for a password. Risk: high (privacy)
- If the switch fails, or the power goes during it, the next start asks for a password. Risk: high (privacy)
- Steam has closed fully before Plasma opens, so Steam starts normally on the desktop.
- After a switch, Plasma asks to unlock its password wallet at most once.

### SES-03. Return to the Steam session

As the owner, I want an icon in Plasma that opens the Steam session, so that going back is one click.

Acceptance:

- The icon is on the desktop and in the application menu, and opens the Steam session with no password.
- With unsaved work open, Plasma asks about it first.
- If I cancel there, I stay in Plasma, and the next login still asks for a password. Risk: high (privacy)

## Picture and sound

### SES-04. Use my screen settings

As the owner, I want the session on my main screen with my settings, so that I never set them again after an update.

Acceptance:

- The session opens on DP-2 at 3840x2160 and 120 Hz.
- The screen, size, and refresh rate are in one settings file, each with a line on what it does.
- Installing or updating leaves that file as it is.
- With DP-2 unplugged, the session opens on another connected screen.
- A setting that cannot be used is named, as SES-08 says, and the file is not changed.

### SES-05. Play with HDR and variable refresh rate

As the owner, I want HDR and variable refresh rate, so that games look as good and run as smoothly as my screen allows.

Acceptance:

- When the screen supports HDR, Steam's display settings can turn it on, and an HDR game shows in HDR.
- When the screen supports variable refresh rate, Steam's settings can turn it on, and the screen's rate follows the game's.
- Both stay as I set them the next time the session starts.
- On a screen without them, the session starts and works as normal.
- Gamescope runs at a higher priority than the game, also after Arch updates it, and games that use Gamescope on the desktop work as before.

### SES-06. See performance and change the volume

As the owner, I want the performance overlay and my volume keys to work, so that I can check and adjust a game without leaving it.

Acceptance:

- Each overlay level in Steam's quick menu shows over a running game, and Off hides it.
- The keyboard's volume up, down, and mute keys change the sound, and Steam shows the level.
- With MangoHud not installed, the session still starts, and the log says why there is no overlay.

### SES-07. See the right time, and no system updates

As the owner, I want Steam to show my computer's time and leave Arch alone, so that nothing changes behind my back.

Acceptance:

- Steam's clock shows the computer's time zone, also after I change it on the desktop and start the session again.
- Nothing done in Steam changes the computer's time zone.
- Steam's system update page says there are no updates, with no error.
- Nothing done in Steam installs, updates, or removes an Arch package. Risk: high (irreversible)
- Steam's updates to itself still work, and stay on the beta.

## When things go wrong

### SES-08. Know why it did not start

As the owner, I want a short reason when the session cannot start, so that I can fix it without searching logs.

Acceptance:

- When the session cannot start, a message says what is wrong in plain words. It stays until I press a key, or for 30 seconds, and then the login screen shows.
- A graphics driver that does not load is named, with the missing file. This is the Mesa fault of 2026-12-24.
- A missing Gamescope or Steam is named, with the command that installs it.
- Each start writes a log that says where it is, and the last five are kept.
- A crash after the session has started also leaves its reason in the log.
- The log holds no passwords or Steam login details. Risk: high (privacy)

### SES-09. Check my setup after an update

As the owner, I want one command that checks my setup, so that I find what an Arch or Steam beta update broke before I want to play.

Acceptance:

- It says OK or what is wrong for each thing the session needs: packages, graphics driver, screen settings, login manager, and installed files.
- It names a helper script the installed Steam looks for and does not find.
- It changes nothing, and needs no `sudo`.

## Installing and removing

### SES-10. Install and update safely

As the owner, I want an installer I can run again at any time, so that updating never costs me my settings or a working session.

Acceptance:

- One command installs or updates, from any folder. Running it twice gives the same result, with no errors.
- It lists the packages that are missing, with the command to install them, and installs none itself.
- If any step fails, it stops, says which, exits with an error, and leaves the version from before working. Risk: high (irreversible)
- A file it did not install is never overwritten without a backup, and it says where the backup is. Risk: high (irreversible)
- The first run replaces today's scripts, and moves the owner's screen settings into the settings file.
- It ends with the check in SES-09.

### SES-11. Remove it cleanly

As the owner, I want an uninstaller that takes away only what was installed, so that my computer is as it was before.

Acceptance:

- It removes each file the installer added, and no other. Risk: high (irreversible)
- It puts back each file the installer backed up.
- It keeps the settings file and the logs, and says where they are. An option removes them too.
- No login without a password is left behind. Risk: high (privacy)
- It works after an install that stopped part way, and says so when there is nothing to remove.
- Plasma and Steam on the desktop work as before.

## Keeping it working

### SES-12. Know what blocks Decky

As the owner, I want the check to name the program that keeps Decky Loader from reaching Steam, so that I do not search for it again.

Acceptance:

- With Decky Loader installed, and another program on port 8080 or 1337, `steam-session-check` names that program or container, and says to give it another port.
- When it cannot name the program without `sudo`, it says which command does.
- Steam and Decky on their own ports are not reported.
- Without Decky Loader, the check says nothing about it.

### SES-13. Go back after a bad update

As the owner, I want to go back to the Gamescope that worked, so that a bad update does not cost me an evening.

Acceptance:

- After Arch updates Gamescope, the session keeps the last version that ran for more than a minute.
- When the new one crashes within its first minute, the message offers the old one with one key. Any other key goes back to the login screen.
- The old one then stays in use until Arch updates Gamescope again, and `steam-session-check` says so.
- When the old one cannot start either, the message says that, and the login screen comes back.
- Arch's own Gamescope is not changed, and the uninstaller removes the old copy too.

### SES-14. Hear about it when an update breaks something

As the owner, I want Plasma to tell me when an update broke the session, so that I find out before I want to play.

Acceptance:

- After Arch updates anything, the setup check runs by itself. On 24 December a small library broke the driver, not Mesa itself.
- When something is wrong, Plasma shows a notice with the first problem, now or at the next login. The same problem is told once.
- When all is well, nothing shows.
- The update itself is never held up, and never fails because of the check.

