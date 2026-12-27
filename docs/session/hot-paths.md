# Hot paths

Where the session spends its time, and what each path may cost. A performance review starts here. The rules that follow from it are the `PERF-` rules in [performance-standards.md](../workflow/performance-standards.md).

## Budgets

| What | Budget | How it is measured |
| --- | --- | --- |
| Our checks before Gamescope starts | 1 second | The log's times, on the host |
| Our own work in a switch, without Steam's or Plasma's | 1 second | The log's times, on the host |
| The setup check, SES-09 | 10 seconds | `time steam-session-check`, on the host: 1.5 seconds on 2026-12-27 |

## How large the data gets

| Data | Typical | Largest it must handle |
| --- | --- | --- |
| One session's log | Under 1 MB | 20 MB, where the log stops growing |
| Steam's own files, read by the setup check | About 1 GB, without the games | 3 GB |

## Hot paths

| Path | Files | Runs | Data it touches | Budget | Rules |
| --- | --- | --- | --- | --- | --- |
| Filtering what Steam prints into the log | `usr/bin/gamescope-session` | While a game runs | Each line Steam prints | No load a game could notice | PERF-BOUND, PERF-ALLOC |
| The checks before Gamescope | `usr/bin/gamescope-session`, `usr/lib/steam-session/setup.sh` | At each start, while the owner waits | The settings, the screens, and the driver's libraries | 1 second | PERF-START |
| A switch | `usr/bin/gamescope-session`, `usr/bin/steamos-session-select`, `usr/bin/steam-session-return`, `etc/xdg/plasma-workspace/shutdown/**`, `usr/lib/steam-session/login-once` | At each switch, while the owner waits | A note, and the login | 1 second | PERF-BOUND |
| The setup check | `usr/bin/steam-session-check`, `usr/lib/steam-session/setup.sh`, `usr/lib/steam-session/update-notice` | When the owner asks. After each update too, in the background, where nobody waits. | Steam's own files, up to 3 GB | 10 seconds | PERF-BOUND |

## Known costs

None yet.
