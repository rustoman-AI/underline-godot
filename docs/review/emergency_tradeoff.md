# Emergency trade-off (fun mode on)

The question: after the season bills landed, were emergency levers still a real choice, or was declining always best?
Bot: careful profile, seeds 1-60, fun on, `sim/pressure_report.gd --emergency=always|never|smart`. Week-40 numbers are
medians over the runs still alive at week 40. Bills = emergency bills per run.

## Before (master: bills 9/9/8/10, ration cut 20% up to 6, salvage +6, rally -4 discontent / +1 hope / 6-week cooldown)

| Variant | Revolts / 60 | Pop w40 | Food w40 (weeks) | Hope w40 | Bills per run |
|---|---|---|---|---|---|
| Smart (bot logic) | 16 | 66 | 2.6 | 53 | 13.9 |
| Always accept | 60 | none alive | | | 82.1 |
| Always decline | 3 | 66 | 2.6 | 50 | 0 |

Declining was clearly best: 3 revolts against 16. Emergencies were not a real choice.

## After (this change)

Emergencies, `data/fun_balance.json` "emergencies":

- Ration cut saves 35% of the meal draw, up to 10 food (was 20%, up to 6).
- Forced salvage gives 10 materials now (was 6).
- Bills: overtime +4 discontent (was 9), ration +4 then +3 (was 9 then 8), salvage +5 (was 10).

The pressure that cheap emergencies used to add now comes from the rally, fun on only, `"tension"`:

- rally_discontent 0 (was -4 through balance.json; the rally still gives +1 hope)
- rally_cooldown 8 weeks (was 6)

Fun off reads balance.json, so it is untouched.

| Variant | Revolts / 60 | Pop w40 | Food w40 (weeks) | Hope w40 | Bills per run |
|---|---|---|---|---|---|
| Smart (bot logic) | 14 | 66 | 2.4 | 54 | 1.0 |
| Always accept | 60 | none alive | | | 70.5 |
| Always decline | 14 | 66 | 2.5 | 53 | 0 |

Smart accepting is no longer worse than declining (14 = 14, hope 54 against 53). Spamming every lever still ends in
revolt in every run, so the levers keep a real cost.

## Targets

| Check | Target | Result |
|---|---|---|
| Careful, fun on | 9-21 revolts (15-35%) | 14 (23%) |
| Follower, fun on | 1-32, must lose some | 12 |
| Expander, fun on | 0-34 | 25 |
| Fun off careful / expander / follower | 18 / 30 / 13, same seeds | 18 / 30 / 13 (check_quiet_toll in the full suite) |
| Smart vs always decline | not worse | 14 vs 14 |

## Rounds tried

All rounds share the emergency set above.

| Round | Extra change | Careful smart / never | Expander | Follower | Verdict |
|---|---|---|---|---|---|
| A | rally -3 / -2 | 5-6 | 25 | 5-6 | careful below band |
| B | food need x1.1 / x1.2 | 7 / 8 | 37 / 35 | | expander over cap |
| C, D | food x1.1 plus more pressure | 9-20 | 37-47 | | expander over cap |
| E | rally -1, cooldown 8 | 8 / 9 | 25 | 8 | careful below band |
| F1 | rally -1, cooldown 10, rally hope 0 | 11 / 12 | 25 | 10 | passes, near bottom of band |
| **F2** | **rally 0, cooldown 8** | **14 / 14** | **25** | **12** | **chosen, centre of band** |

F1 also passes, and there smart beats never by one revolt, but that is inside run-to-run noise. F2 sits nearer the
middle of the careful band and keeps the rally's hope reward, so it was chosen.

## When to accept, when to decline

Accept an emergency when this week's stores plus the harvest will not feed everyone (ration cut), or when materials are
almost gone and the stores hold two weeks of food (forced salvage). Decline when discontent is over 50 or the revolt
warning shows, because the bill lands within two weeks and can tip a revolt.

The same rule (`FunEmergencies.advice`) drives the careful bot and a hint line on the Emergency card, so a player sees
the choice the bot makes. The hint is on-screen text only, so no recording goes stale. Shots in
[emergency_hint/](emergency_hint/): `emergency_hint_<en|ru>_<none|hold|ration_cut|forced_salvage>.png`.
