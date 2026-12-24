# Session: data model

This area has no database: it stores nothing but the small files below, and only our own scripts read them.

## At a glance

- **Store.** Plain text files, in the places Linux keeps settings, logs, and state.
- **Sensitive.** No file holds a password or a Steam login. The log leaves out Steam account numbers.
- **Deleting.** The uninstaller removes all but the settings and the logs, and those too with `--purge`.

## Files

| File | What it holds | Kept |
| --- | --- | --- |
| `~/.config/steam-session/settings.conf` | `SCREEN`, `WIDTH`, `HEIGHT`, and `REFRESH`, each with a line on what it does | Until `--purge` |
| `~/.local/state/steam-session/session-<time>.log` | What one session printed. Only the owner can read it. | The last five |
| `$XDG_RUNTIME_DIR/steam-session-next` | The note for a switch: `plasma` or `steam` | Until the switch, or logging out |
| `/etc/plasmalogin.conf.d/zz-steam-session.conf` | Empty, or the one login allowed | Empty again within 60 seconds |
| `/var/lib/steam-session/installed` | Each file the installer added, with its checksum | Until uninstalled |
| `/var/lib/steam-session/backup/` | Files that were there before, and not ours | Until uninstalled, then put back |
