# Season-aware revolt warning and fun-mode tuning, 2026-12-06

Follows `pressure_report_fun_on.md` (options B and E). The cough season's +9 a week is unchanged.

## 1. Season-aware warning

`Game.revolt_warning(early := true)`:
- The late line works as before: "Revolt in about N weeks", from 70 discontent.
- The new early line shows when discontent reaches 55 (`revolt_risk`), or when the announced season would push
  discontent past 70 within 3 weeks (`revolt_risk_weeks`).
- It names the cause and the cost, for example "Revolt risk. Cough season: +14 a week for 3 weeks." or "Cough
  season in 2 weeks: ...". The +14 is the season's own push plus the hardship it counts as. The usual fixes are
  listed after it.
- Music still turns tense only on the late line (`revolt_warning(false)`).

Over 60 seeds with fun mode on, the early line shows a median of 10 to 20 weeks before a revolt, and at least
3 weeks before in every revolt (44 of 44).

## 2. Bots react to the warning

These are existing actions only, and they apply only with fun mode on, while the early line is showing
(`Bot._calm`):
- **careful and follower:** build a meeting hall if there is none and materials allow, staff it, rally when
  allowed, and enact the soup_line law if rationing is off;
- **every bot:** when the warning is up, the discontent weight in the card choice goes from 2 to 5;
- **expander:** no new reaction, since it plays for growth.

## 3. Chosen values (fun mode only)

Only fun mode reads these, so fun mode off is unchanged.
- **`data/fun_balance.json` "tension"** (new section, read by `Game.tune()` only with fun mode on):

| Lever | Was | Now |
|---|---|---|
| hardship_discontent | 5 | **4** |
| hardship_discontent_early (before week 16) | 2 | **3** |
| settled_discontent | -1 | -1 (unchanged) |

- **`data/fun_balance.json` "emergencies"** (these bills only exist in fun mode):

| Lever | Was | Now |
|---|---|---|
| overtime_w1_discontent | 3 | **9** |
| ration_w1_discontent | 3 | **9** |
| ration_w2_discontent | 2 | **8** |
| salvage_w1_discontent | 4 | **10** |

The emergency cards stated their cost in fixed text ("discontent +3"). They now read the numbers from
fun_balance.json, so a card always shows the real bill.

## Before and after (revolts, seeds 1-60)

| Bot | Fun on, before | Fun on, after | Target | Fun off, before | Fun off, after |
|---|---|---|---|---|---|
| careful | 48 (80%) | **16 (27%)** | 15-35% (9-21) | 18 | 18 |
| expander | 27 | **25** | 0-34 | 30 | 30 |
| follower | 35 | **3** | 1-32, must lose | 13 | 13 |

Fun mode off: check_quiet_toll matches master's outcome on all 60 careful seeds, and `--fun=off` gives the same
counts as before.

## How the values were found

All runs had fun mode on, with the bot reactions active. Settled stayed at -1 unless noted.

| Variant | Careful | Expander | Follower |
|---|---|---|---|
| hardship 5 (old) | 9 | 24 | 1 |
| hardship 4 | 7 | 12 | 1 |
| hardship 4, settled -2 | 2 | 3 | 0 |
| hardship 4, settled 0 | 14 | 58 | 19 |
| hardship 4, early 3 | 3 | 25 | 3 |
| hardship 4, early 4 | 9 | 39 | 4 |
| hardship 4, ramp week 12 | 3 | 16 | 2 |
| hardship 4, early 3, emergencies +4 | 9 | 25 | 3 |
| **hardship 4, early 3, emergencies +6 (chosen)** | **16** | **25** | **3** |
| hardship 4, early 3, emergencies +8 | 16 | not run | 3 |

What the runs showed:
- With the reactions in place, careful and follower calm things well. Hardship alone could not bring careful back
  into its band without pushing the expander past 34, because the expander does not react.
- Settled relief at 0 broke the expander (58 of 60).
- Emergency bills hit only the bots that use emergencies, so careful moved and the expander did not.
- The follower uses no emergencies, so it stays at 3: it loses, but rarely.

Reproduce:

    godot --headless --path . -s res://sim/pressure_report.gd
    godot --headless --path . -s res://sim/pressure_report.gd -- --fun=off
