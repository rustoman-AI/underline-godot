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

- rally_discontent -1 (was -4 through balance.json): a rally still calms people, a little
- rally_hope 0 (was +1)
- rally_cooldown 10 weeks (was 6)

The rally confirm card and the revolt-warning fix line now state the effect from the tuning ("Discontent -1." with fun
on, "Discontent -4. Hope +1." with fun off), leaving out any part that is zero.

Fun off reads balance.json, so it is untouched.

| Variant | Revolts / 60 | Pop w40 | Food w40 (weeks) | Hope w40 | Bills per run |
|---|---|---|---|---|---|
| Smart (bot logic) | 11 | 66 | 2.6 | 51 | 1.0 |
| Always accept | 60 | none alive | | | 71.5 |
| Always decline | 12 | 66 | 2.6 | 50 | 0 |

Smart accepting is no longer worse than declining (11 against 12, hope 51 against 50). Spamming every lever still ends in
revolt in every run, so the levers keep a real cost.

## Targets

| Check | Target | Result |
|---|---|---|
| Careful, fun on | 9-21 revolts (15-35%) | 11 (18%) |
| Follower, fun on | 1-32, must lose some | 10 |
| Expander, fun on | 0-34 | 25 |
| Fun off careful / expander / follower | 18 / 30 / 13, same seeds | 18 / 30 / 13 (check_quiet_toll in the full suite) |
| Smart vs always decline | not worse | 11 vs 12 |

## Rounds tried

All rounds share the emergency set above.

| Round | Extra change | Careful smart / never | Expander | Follower | Verdict |
|---|---|---|---|---|---|
| A | rally -3 / -2 | 5-6 | 25 | 5-6 | careful below band |
| B | food need x1.1 / x1.2 | 7 / 8 | 37 / 35 | | expander over cap |
| C, D | food x1.1 plus more pressure | 9-20 | 37-47 | | expander over cap |
| E | rally -1, cooldown 8 | 8 / 9 | 25 | 8 | careful below band |
| **F1** | **rally -1, cooldown 10, rally hope 0** | **11 / 12** | **25** | **10** | **chosen (owner, 2026-12-08)** |
| F2 | rally 0, cooldown 8 | 14 / 14 | 25 | 12 | passes, shipped first, replaced |

F2 shipped first (centre of the band). The owner switched to F1 on 2026-12-08: a rally must actually calm people,
since the revolt warning advises one. The final numbers above are from a fresh run with no overrides.

## When to accept, when to decline

Accept an emergency when this week's stores plus the harvest will not feed everyone (ration cut), or when materials are
almost gone and the stores hold two weeks of food (forced salvage). Decline when discontent is over 50 or the revolt
warning shows, because the bill lands within two weeks and can tip a revolt.

The same rule (`FunEmergencies.advice`) drives the careful bot and a hint line on the Emergency card, so a player sees
the choice the bot makes. The hint is on-screen text only, so no recording goes stale. Shots in
[emergency_hint/](emergency_hint/): `emergency_hint_<en|ru>_<none|hold|ration_cut|forced_salvage>.png`.
