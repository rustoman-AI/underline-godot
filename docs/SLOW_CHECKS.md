# Slow balance job

Run before a release. It is not part of `tools/check.ps1`, not even with `-All`.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check_slow.ps1
```

The job runs two checks side by side, each with its own user folder:

| Check | Seeds | Bots | Mode |
|---|---|---|---|
| `check_book_of_laws --seeds=120` | 1-120 | careful, watch, chapel, market | fun off |
| `check_fun_balance --seeds=120` | 1-120 | careful, expander, follower | fun on |

- `check_fun_balance` splits its seeds over 4 child processes, because a fun-on run takes about 5 s. The same check runs at 60 seeds in the default suite, with the owner bands from 10 Dec.
- The whole job takes about 15 minutes on this machine.
- It prints each bot's losses and band and exits 1 if either check fails or runs past `-TimeoutSeconds` (2400 by default).
- Logs and `results.json` go to `build/checks/slow-<stamp>/`.

## Bands and where they come from

The rule is in `docs/DECISIONS.md` (9 Dec): a band is at least twice the spread the same build shows between seed sets of that size. A difference of 2 or fewer losses out of 60 is noise.

The 120-seed bands come from seeds 1-600 split into five sets of 120, measured on 10 Dec at master 21eddb1 plus the gates. Each band is the mean plus or minus the spread, so it is twice the spread wide and covers every observed set.

| Bot | 120-seed sets (1-120 … 481-600) | Mean | Band (120 seeds) | Default gate (60 seeds) |
|---|---|---|---|---|
| careful, fun off | 35 39 33 35 34 | 35 | 29-41 | 9-21 |
| watch | 19 31 14 22 13 | 20 | 2-38 | 2-26 |
| chapel | 23 33 17 28 21 | 24 | 8-40 | 6-22 |
| market | 41 29 25 24 19 | 28 | 6-50 | 4-36 |
| careful, fun on | 37 33 39 31 35 | 35 | 27-43 | 9-27 |
| expander, fun on | 52 69 64 64 61 | 62 | 45-79 | 0-40 |
| follower, fun on | 19 29 28 31 28 | 27 | 15-39 (must lose) | 1-32 |

Relative to the run length, the slow bands are tighter than the 60-seed ones. For example, fun-on careful at 60 seeds allows 15% to 45% losses; at 120 seeds it allows 22% to 36%. The creed bots stay wide because they really do swing that much between seed sets. To narrow them further, run more seeds, don't tune content.

When content moves a slow band on purpose, re-measure the five sets (the scratch method is in `docs/review/morning_2026-12-09.md`) and re-derive the band the same way. Don't move a band by hand to fit one run.
