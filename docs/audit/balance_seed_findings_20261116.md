# Careful resource gate: seeded diagnosis

The legacy careful bot still fails the existing resource envelope on 10 of seeds
1–30. No production balance number, bot policy or P87 reference hash was changed.
The shared loss corridor and the resource envelope are separate assertions.

Reproduce with `sim/balance_diagnostics.gd`. Detailed per-week data is written to
`build/balance_seed_diagnostics.json`; summary is in `build/overnight-balance-diagnostics.log`.

| Seed | Population at W40 | Median food buffer | Shortage weeks | Failed criterion |
| --- | ---: | ---: | ---: | --- |
| 7 | 72 | 4.77 | 0 | Population above 70 |
| 15 | 72 | 3.05 | 0 | Population above 70 |
| 17 | 62 | 5.25 | 0 | Food buffer above 5 |
| 22 | 64 | 5.25 | 0 | Food buffer above 5 |
| 23 | Ends early | 0.77 | 4 | More than 2 shortage weeks |
| 24 | 72 | 5.25 | 0 | Population and food buffer |
| 25 | 59 | 5.58 | 0 | Food buffer above 5 |
| 26 | 74 | 4.92 | 0 | Population above 70 |
| 29 | 72 | 3.93 | 0 | Population above 70 |
| 30 | Ends early | 0.46 | 6 | More than 2 shortage weeks |

## Causes in the existing policy

Population: `sim/bot.gd`'s station project policy builds quarters while population
is below 62 (and uses a separate overcrowding branch below 66). It does not reserve
an upper population budget. In `sim/game.gd`, `_grow` then fills available housing
when the food-buffer condition allows it. The policy threshold is evaluated when
building, not when later births or arrivals fill those beds. It is not a population
cap. Seeds 7, 15, 24, 26 and 29 consequently reach 72–74.

Food reserves: the careful bot continues staffing productive hydroponics and keeping
its reserve. Crew veterans, skills, merged-room output and station benefits increase
production. Its policy has no rule to reduce reserves at five weeks. Four listed
seeds exceed that efficiency target while having no shortages; these are not save
errors or lost-stock bugs. The actual forecast now includes these benefits rather
than under-reporting them.

Food shortfalls: seeds 23 and 30 expose a real policy blind spot. Both have two
hydroponics by the time food runs short. The recovery build branch requires
`room_count("hydroponics") < 2`, so it cannot add a third when demand outgrows supply.
Other projects and the intentional every-sixth-week pause can take priority over
restoring supply. The legacy policy is intentionally imperfect to exercise losses.

- Seed 23: W9–14 population 37, output 11 food versus demand 13. Its buffer falls
  from 0.77 in W9 to 0.15 in W10 and zero in W11. Actual food shortages are W12–15,
  of 2, 2, 5 and 2 units. W12 is also an intentional skipped build week. No air
  shortage occurs in these four weeks.
- Seed 30: W9–15 population 39, output 11 food versus demand 13. Buffer 0.31 in W9,
  0.08 in W10, zero in W11. Food shortfalls occur in W11–15 and W18, of 1, 2, 1,
  2, 5 and 4 units. W12 and W18 are intentional skipped build weeks. Again the
  recorded shortfalls are food, not air.

## Recommended decision after live play

Preserve the legacy bot unchanged for P87 regression coverage. Decide whether the
commercial standard campaign should enforce 70 population and five weeks' reserve
as hard success limits, or use them as observational efficiency metrics. The current
`check_balance` limits remain strict and continue failing until that decision.

If those limits stay mandatory, add a distinct standard/fun-enabled bot policy that
forecasts demand and paid obligations, permits an affordable third hydroponics when
needed, and budgets future housing growth. Validate it on seeds 1–60 plus the held-out
61–120 cohort. Do not silently replace the legacy policy or restamp its hashes.

The old 30% careful-loss ceiling in `bot_run` was reconciled to the already documented
15–35% `BalanceTargets` corridor. Exact P87 checks still assert the preserved 20/60
outcome and individual hashes. Resource/population/shortage limits were not widened.
