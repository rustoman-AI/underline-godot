# Mid and late game pressure with fun mode on (report only)

Tool: `sim/pressure_report.gd`. It runs the bots on seeds 1 to 60 and records each week's discontent, whether the
revolt warning was on screen before End turn, and where discontent and hope came from. `--fun=off` runs the same
seeds without fun mode; `--bal=key:value` overrides balance values in memory for a what-if run. No game file was
changed.

    godot --headless --path . -s res://sim/pressure_report.gd -- --profiles=careful,expander,follower

## Endings

| Bot | Fun | Revolts | Pop over 70 at end | Food over 5 wk at end | Either |
|---|---|---|---|---|---|
| careful | off | 18/60 | 13/60 | 0/60 | 13/60 |
| careful | **on** | **48/60** | 4/60 | 3/60 | **7/60** |
| expander | off | 30/60 | 12/60 | 0/60 | 12/60 |
| expander | on | 27/60 | 6/60 | 0/60 | 6/60 |
| follower | off | 13/60 | 2/60 | 0/60 | 2/60 |
| follower | on | 35/60 | 4/60 | 1/60 | 5/60 |

Careful with fun mode on: median population at the end is 56 (p90 68, max 83). Median food at the end is 3.1 weeks of
meals (p90 4.2, max 5.1). **The careful bot no longer ends rich**: 7 seeds of 60 end with population over 70 or food
over 5 weeks. The problem has flipped. With fun mode on, careful revolts in 48 of 60 seeds; 44 of those revolts
come in weeks 29 to 38. The intended loss band (DEC-L) is 15 to 35%.

## Why weeks 29 to 38

The cough season starts at week 30 (±2) and lasts 3 weeks. It adds +9 discontent a week (owner-settled), and the
season also counts as a hardship, which adds another +5 a week. That makes +14 a week, about +42 over the season.
Every bot's revolts cluster right there.

Discontent per careful run, by source (mean over 60 seeds):

| Source | Fun off | Fun on |
|---|---|---|
| season | +43.5 | +36.9 (more runs end before the season is over) |
| hardship | +38.3 | +40.5 |
| settled relief | -27.1 | **-19.2** |
| emergency bills | 0 | **+4.8** |
| despair | +0.1 | +1.7 |
| hope from births | +28.5 | **+21.2** |

Fun mode's emergencies and debts give careful fewer quiet weeks (less settled relief) and add bills. Births also
fall, which means less hope and a smaller population. Together that is about +11 discontent per run before the
cough season, enough to tip most runs over 100 during it.

## Is the revolt warned in the forecast?

Yes, every time: in all 48 careful, 27 expander and 35 follower revolts, the revolt line was on screen before the
End turn that led to the revolt. **But usually only 2 weeks ahead** (median 2 for expander and follower, 7 for
careful). The warning starts at 70 discontent, and at +14 a week that leaves two turns, which is not enough to
turn things round. The season itself is announced 2 weeks before it starts, but the forecast does not add the
season's push to the revolt outlook.

## Proposals (numbers measured on careful and follower, fun on, seeds 1-60)

| Option | Careful revolts | Follower revolts | Note |
|---|---|---|---|
| Now | 48/60 | 35/60 | |
| A. `settled_discontent` -1 → -2 | **25/60** | 0/60 | Careful lands in the loss band, but the follower never loses |
| B. `hardship_discontent` 5 → 4 | 39/60 | 15/60 | Follower in band, careful still too high |
| C. `hardship_ramp_week` 16 → 20 | 43/60 | 30/60 | Small effect |
| D. A season stops counting as a hardship (code change) | not measured | not measured | Removes the double +5 during seasons: up to -45 per run |
| E. Warning only: start the revolt line at 55, or add the announced season push to the revolt outlook | no change | no change | At 55, the warning comes a median 10 to 13 weeks ahead; 3+ weeks ahead in 82 of 83 revolts |

My recommendation:
- **E**, the season-aware warning: the line says "the cough season in 2 weeks will add about 42; revolt likely".
  It changes no balance and answers the "warned before it happens" question properly.
- **Either A at -2 for fun mode only, or B**, then re-measure. A alone overshoots for the follower; B alone is not
  enough for careful.

Your decision; nothing is changed.

**Decided:** E plus B, then tuned. See `season_warning_tuning.md`.
