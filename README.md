<h1 align="center">Plasma Steam Session</h1>

<p align="center">
  A full-screen Steam session for a desktop PC, on the login screen next to Plasma.<br>
  Like a Steam Deck, on your own Arch Linux.
</p>

<p align="center">
  <img src="docs/images/hero.svg" alt="The login screen asks for a password, then opens Steam. Steam and Plasma switch back and forth without one." width="900">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Arch_Linux-1793D1?logo=archlinux&logoColor=white" alt="Arch Linux">
  <img src="https://img.shields.io/badge/KDE_Plasma-1D99F3?logo=kdeplasma&logoColor=white" alt="KDE Plasma">
  <img src="https://img.shields.io/badge/Graphics-AMD-ED1C24?logo=amd&logoColor=white" alt="AMD graphics">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green" alt="MIT license"></a>
</p>

Pick **Steam (Gamescope)** when you log in, and Steam runs on its own, with no desktop behind it. HDR, variable refresh rate, the performance overlay, and your volume keys all work.

## What you get

- **Quick switching.** Switch to Desktop in Steam opens Plasma, and **Return to Gaming Mode** on the desktop goes back. Neither asks for a password.
- **Still locked.** Your password is asked for each time the computer starts, and after a normal logout.
- **Settings that stay.** Your screen, size, and refresh rate are in one file that updates never touch.
- **A reason when it fails.** When Steam cannot start, the screen says why and what to do. The details are in a log.
- **A smoother picture.** Gamescope runs at a higher priority than the game, and pacman keeps that in place.
- **Ready for bad updates.** Plasma tells you when an Arch update breaks the session, and one key goes back to the Gamescope that worked.
- **A clean way out.** The installer undoes itself when a step fails, and the uninstaller removes only what was installed.

## What you need

| Part | What |
| --- | --- |
| System | Arch Linux, with the `multilib` repository on |
| Graphics | An AMD card |
| Desktop | KDE Plasma, with Plasma Login Manager |
| Packages | `gamescope`, `steam`, `vulkan-radeon`, `lib32-vulkan-radeon`, and `mangohud` for the overlay |

It is made for this setup, and tested on no other. For another distribution, graphics card, or login screen, see [the original project](#credits).

## Install

1. Get it:

   ```bash
   git clone https://github.com/ordinarylinuxuser/plasma-steam-session.git ~/steam-session
   ```

2. Install it. This says which packages are missing, and installs none itself:

   ```bash
   sudo ~/steam-session/installer.sh
   ```

3. Restart the computer, and pick **Steam (Gamescope)** on the login screen.

## Everyday use

| To | Do this |
| --- | --- |
| Go to the desktop | Steam menu → Power → Switch to Desktop |
| Go back to Steam | The Return to Gaming Mode icon |
| Change the screen, size, or refresh rate | Edit `~/.config/steam-session/settings.conf` |
| Check that all is well, such as after an update | `steam-session-check` |
| Update | `git -C ~/steam-session pull`, then [look](#is-switching-without-a-password-safe), and run the installer again |
| Remove it | `sudo ~/steam-session/uninstaller.sh`, with `--purge` to remove your settings and logs too |

The settings file has these four, each with a note on what it does:

```ini
SCREEN=DP-2
WIDTH=3840
HEIGHT=2160
REFRESH=120
```

With that screen unplugged, the session opens on another one, at that screen's own size.

## When something is wrong

Start with `steam-session-check`. It changes nothing, and names what is wrong and how to fix it.

<details>
<summary><b>Steam does not start, or a message shows</b></summary>

The message says what to do, and a key goes back to the login screen. The newest file in `~/.local/state/steam-session/` has the details. It leaves out the account numbers and login tokens it knows, but look it over before you share it.
</details>

<details>
<summary><b>The graphics driver does not load after an update</b></summary>

This happens when Mesa is held back while the rest of Arch moves on. Take the `mesa` and `vulkan` packages out of `IgnorePkg` in `/etc/pacman.conf`, then run `sudo pacman -Syu`.
</details>

<details>
<summary><b>Decky Loader needs a restart, or CSS Loader changes nothing</b></summary>

Both reach Steam on port 8080, and another program has it. `steam-session-check` names it. Give that program another port.
</details>

<details>
<summary><b>Wi-Fi works in Plasma, and not in Steam</b></summary>

The password of the network is saved for your desktop only. In Plasma's network settings, open the connection, and under Wi-Fi Security store the password for all users. It is then saved unencrypted, in a file only root can read.
</details>

<details>
<summary><b>The login screen does not come back</b></summary>

Press `Ctrl+Alt+F3` for a text login. From there, `sudo ~/steam-session/uninstaller.sh` removes the session, and a restart brings the login screen back.
</details>

More, with causes, is in the [troubleshooting log](docs/log/troubleshooting.md).

## Is switching without a password safe?

A switch allows one login, to your own account, at the moment you ask for it.

- It is taken back once you are in, or after 60 seconds.
- It is kept in memory only, so a restart or a power cut always ends it.
- Only someone at an open session of yours can ask for it. So lock Plasma when you leave, and know that anyone at an open Steam session can reach your desktop.

The installer runs with `sudo` from your own folder, so a program of yours could change it first. Before you run it, this should print nothing:

```bash
git -C ~/steam-session status --short
```

How it works is in [the architecture](docs/session/architecture.md#switching), and what it protects against is in [the threat model](docs/session/threat-model.md).

## Change it yourself

The folders `usr/` and `etc/` hold every file just as it is installed. The [architecture](docs/session/architecture.md) says what each one does, and the [user stories](docs/session/user-stories.md) say what must keep working.

```bash
for test in tests/*.test.sh; do bash "$test"; done
```

The tests need no root, and touch nothing outside a temporary folder.

## Credits

This began as a fork of [steam-using-gamescope-guide](https://github.com/shahnawazshahin/steam-using-gamescope-guide) by Shahnawaz Shahin, whose [guide](docs/GUIDE.md) explains how a Steam session works from the ground up. It learned from the sessions of [SteamOS](https://github.com/1Naim/gamescope-session-steamos) and [CachyOS](https://github.com/CachyOS/gamescope-session), and stands on [Gamescope](https://github.com/ValveSoftware/gamescope) and [MangoHud](https://github.com/flightlessmango/MangoHud).

Released under the [MIT license](LICENSE). Not connected with Valve or KDE.
