# Hot paths

Where the session spends its time, and what each path may cost. A performance review starts here. The rules that follow from it are the `PERF-` rules in [code-standards.md](../workflow/code-standards.md).

## Budgets

| What | Budget | How it is measured |
| --- | --- | --- |
| Our checks before Gamescope starts | 1 second | The log's times, on the host |
| Our own work in a switch, without Steam's or Plasma's | 1 second | The log's times, on the host |
| The setup check, SES-09 | 10 seconds | `time steam-session-check`, on the host |

## How large the data gets

| Data | Typical | Largest it must handle |
| --- | --- | --- |
| One session's log | Under 1 MB | 20 MB, where the log stops growing |
| Steam's own files, read by the setup check | About 1 GB, without the games | 3 GB |

## Hot paths

| Path | Files | Runs | Data it touches | Budget | Rules |
| --- | --- | --- | --- | --- | --- |
| Filtering what Steam prints into the log | `usr/bin/gamescope-session` | While a game runs | Each line Steam prints | No load a game could notice | PERF-BOUND, PERF-ALLOC |

## Known costs

None yet.
