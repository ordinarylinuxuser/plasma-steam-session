# Session: data model

This area has no database: it stores nothing but the small files below, and only our own scripts read them.

## At a glance

- **Store.** Plain text files, in the places Linux keeps settings, logs, and state.
- **Sensitive.** No file holds a password. The log leaves out Steam account numbers and login tokens, as far as their forms are known.
- **Deleting.** The uninstaller removes all but the settings, the logs, and the copies in `kept/`, and those too with `--purge`.

## Files

| File | What it holds | Kept |
| --- | --- | --- |
| `~/.config/steam-session/settings.conf` | `SCREEN`, `WIDTH`, `HEIGHT`, and `REFRESH`, each with a line on what it does | Until `--purge` |
| `~/.local/state/steam-session/session-<time>.log` | What one session printed. Only the owner can read it. | The last five |
| `$XDG_RUNTIME_DIR/steam-session-next` | The note for a switch: `plasma` or `steam` | Until the switch, or logging out |
| `~/.local/state/steam-session/gamescope.before` | The last Gamescope that ran for more than a minute | Until a newer one has, or uninstalled |
| `~/.local/state/steam-session/use-gamescope-before` | That the owner went back to it, and the checksum of the one that crashed | Until Arch updates Gamescope |
| `~/.local/state/steam-session/update-checked` | Which update was checked last, and what was wrong then | Until uninstalled |
| `~/.local/state/steam-session/last-switch-failed` | Why the last Return to Gaming Mode needed a password | Until one works, or uninstalled |
| `/etc/plasmalogin.conf.d/zz-steam-session.conf` | A link to the next one, for the login manager | Until uninstalled |
| `/run/steam-session/login.conf` | Empty, or the one login allowed | Empty again within 60 seconds, and at each restart |
| `/run/steam-session/request` | Who asked for a login, and to what | Until the service has read it |
| `/usr/lib/steam-session/gamescope` | The session's own copy of Gamescope, by D-SES-012 | Until uninstalled, renewed with each update |
| `/var/lib/steam-session/installed` | Each file the installer added, with its checksum | Until uninstalled |
| `/var/lib/steam-session/folders` | The folders the installer made | Until uninstalled |
| `/var/lib/steam-session/first-install` | When it was first installed, to tell if a restart is due | Until uninstalled |
| `/var/lib/steam-session/updated` | Nothing. Its time is that of the last Arch update. | Until uninstalled |
| `/var/lib/steam-session/kept/` | The original project's scripts, and scripts of ours that the owner changed | Until `--purge` |
| `/var/lib/steam-session/backup/` | Files that were there before, and not ours | Until uninstalled, then put back |
