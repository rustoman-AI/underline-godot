# Underline: pressure, relief and the next dawn

Design and implementation handoff for Antigravity. November 15, 2026.
Audited base: `e97db72`, after fetching and fast-forwarding `origin/master`.
Status: proposed gameplay, authored VO copy, no new mechanics enabled by this handoff.

## 1. Product promise and current evidence

Within fifteen minutes the player must save a room, commit to a person, and face the
cost of that decision. The reward is seeing the station remember, then finding a new
reason to care about next week. Target satisfaction and voluntary return, not compulsive
grind. A compelling dawn is also a safe place to save and stop.

The latest 25 commits were reviewed with `git log -n 25 --oneline`. They concentrate
on living-station overlap fixes (#111), restrained room/hub/event art (#120), platform
labels (#106), dawn layering and press feedback (#118/#115/#114), live-language HUD
refresh (#117), and full-stat comparison in the feel gate (#116). Do not undo these
layout, feedback or language fixes to install the new design.

The current source is ahead of the P87 audit:

| Existing system | Exact implementation and implication |
| --- | --- |
| Week loop | `sim/game.gd`: `end_week`, `_dawn`, `_dawn_after_orders`, `_night`; `ui/station.gd`: `_end_turn`. Rival/night consequences precede the next dawn. |
| Room overtime | `sim/game.gd`: `push_preview`, `_apply_push`, `_resolve_pushes`; `sim/check_push.gd`. Existing repeat risk and skilled cover must remain visible. |
| Salvage | `sim/game.gd`: `SALVAGE_NODES`, `salvage_def`, `salvage_gate`, `_gain_blueprint`; `sim/check_salvage.gd`. Stock owns blueprints; tier 1 needs one, stripping costs 4 materials every 3 weeks. |
| Raid and breach | `sim/game.gd`: `_raid_gate`, `_assault_gate`, `_breach_gate`, raid-share helpers; `sim/check_raid_share.gd`, `sim/check_slice.gd`. Raid intel 2 and existing assault prerequisites stay meaningful. |
| Listening | `sim/game.gd`: `_listening_post_online`, `intent_hide_chance`; `sim/check_listening.gd`; `data/rooms.json`. Listening should reduce uncertainty, not create a second intel currency. |
| Night expeditions | `sim/night_runs.gd`, `data/sites.json`, `data/night_runs.json`, `sim/check_night_runs.gd`; existing danger 1–3 and 6 backpack units per runner. Distinct from the older tunnel `expedition` state in `sim/game.gd`. |
| Dawn feedback | `ui/feel/`, `ui/yard_float_stack.gd`, `data/feel.json`, `sim/check_feel.gd`, `sim/check_notice_layout.gd`. Reuse the existing card and receipt presentation. |
| Power comparison | `sim/cutplan.gd`, `data/cutplan.json`, `sim/check_keep_the_lights.gd`. Preview is detached and must never advance simulation. |
| Decisions remembered | Receipt helpers in `sim/game.gd`, `data/decision_receipts.json`, `sim/between_shifts.gd`, `sim/room_trace.gd`. Feed existing memories instead of adding a parallel diary. |
| Text and speech | `sim/copy.gd`, `data/ru.json`, `data/ui_strings.json`, `sim/voice.gd`, `data/vo/`. The requested `audio/vo_manifest.json` is an authoring input, not a runtime registry. |
| Save contract | `sim/game.gd`: `SAVE_SCHEMA = 27`, `PERSIST`, `RNG_KEYS`, `export_state`, `stage_state`; `sim/save_game.gd`, `sim/check_save.gd`. Proposed persistent state needs a new migration. |

Honor `docs/DESIGN_FRAME.md`: no new currency, at most four substantial decisions
per week, optional systems cannot gate the story endings. The player manages one
station. Art, canon, four skill checks and the existing story remain intact.

## 2. First fifteen minutes: Weeks 1–3

Timings are playtest targets, not forced delays. Keep the existing quick-start crew
assignments; do not require empty-room setup before the first choice. Opening cards
replace one generic dawn event in their week. Never stack two mandatory story cards.

| Time and week | Playable beat | Exact stakes and follow-through |
| --- | --- | --- |
| 0:00–1:30, W1 | The relay fails. Show the generator and the named engineer in the same view. | First frame shows food, air and power runway; the alarm is a specific fault, not a fake near-death resource bar. No automatic deaths. |
| 1:30–4:00, W1 | Choose repair or temporary blackout. | **Repair:** pay 4 materials now, restore relay and gain 1 hope. **Blackout:** pay nothing now, reduce current power by `min(4, stock.power)`, leave relay fault active, book a W2 repair bill of 6 materials. Do not also apply the blackout immediately as a random brownout. |
| 4:00–6:00, W1 | Preview and end the week. | Repair option disabled with an explicit cost if unaffordable; blackout always available. Show the W2 bill before confirmation and in the forecast. Replace one randomly selected W1 minor event, do not add another crisis. |
| 6:00–10:00, W2 | A tapping signal offers a choice: aid or scout the route. | **Aid:** 4 food, gain 2 hope and one existing first-contact receipt. **Scout:** select one eligible runner and confirm an existing danger-1 site through `NightRuns.send`, with the normal absence and pack rules. No invented site or resident. If no runner/site qualifies, replace Scout with a free mark-for-later action. Resolve W1 bill first. If insufficient materials for a deferred bill, pay what exists, leave the relay fault, show a repair action for the remainder; no negative stock or repeated penalty. |
| 10:00–15:00, W3 | First optional depth decision. | Use the selected danger-1 night-run site if runners and capacity are eligible. At depth 1 show held loot and **Extract** or **Push deeper**. Declining expedition instead exposes the existing strip-scrap action when affordable; neither path blocks End Week or the story. |

W1 copy: EN **The relay is burning. The room is still full.** RU **Реле горит. В комнате ещё люди.**
W2 copy: EN **Three taps. A pause. Someone knows our signal.** RU **Три стука. Пауза. По ту сторону знают наш сигнал.**
W3 copy: EN **The pack is full. The tunnel keeps going.** RU **Рюкзак полон. Тоннель идёт дальше.**
Use that W3 line only when the returned pack actually fills capacity; otherwise use
the neutral depth-offer VO. A W2 dispatch can produce the W3 depth choice. Players
who aid or postpone can launch in W3 and receive their depth choice in W4; do not
grant free unseen loot to force the tutorial timing. Measure the 15-minute depth
target on the scouting branch and first expedition offer on the other branch.

Implementation: add `data/fun_opening.json`, load and validate it in `sim/catalog.gd`,
schedule through a new `sim/fun_director.gd` called from `_dawn_after_orders`. Opening
state is `{step, relay_fault, repair_due, repair_remaining, route_site}`. Apply all
choices through `Game.apply`; use existing event rendering and decision receipts.
W1–3 quiet economic actions remain available. Skip onboarding for migrated runs.

## 3. Pressure moments: breakdown or Second Wind

Use derived stress, never a new stress currency. One station moment can be eligible
when hope <= 20 OR discontent >= 80 OR both food and air buffers < 1 week.
A raid moment can be eligible after the existing preview identifies at least one
named resident at risk and the action is confirmed. Opening stress moments start W4.
Raid/expedition moments never fire for an abandoned preview or disabled action.

At most one roll per station per 3 weeks, one roll per confirmed party dispatch, and
one moment total in a week. Global cooldown wins over the per-dispatch allowance.
For station moments ignore dead, absent, injured or already selected residents.
For party moments use only that committed dispatch's living roster, including its
members currently marked away; exclude pre-existing injuries, not the new injury
that Second Wind may prevent. Stable sort eligible IDs.
No eligible person means no draw and no event. Store the chosen person before display.
The moment is an outcome receipt, not a mandatory extra decision.

| Roll interval, 0–99 | Outcome | Bounded mechanical effect |
| --- | --- | --- |
| 0–9 | Second Wind, 10% | Station: +3 hope. Party: upgrade exactly one would-be new injury to safe return. No resurrection, extra attack multiplier or guaranteed win. |
| 10–39 | Breakdown, 30% | Station: one staffed productive room loses 2 units of its main output this night, clamped at zero. Party: lose up to 2 unbanked common-loot units after the existing combat result. No additional death roll. |
| 40–99 | Holds together, 60% | No mechanical change; a short line may replace generic flavor. |

No recursive triggers: the result cannot produce another pressure check this week.
Store both pre-mitigation injury data and the mitigated result so the report can name
who was saved. If no new injury exists, party Second Wind grants +2 hope instead.
Display actual effect, never promise a benefit that did not happen.

New `sim/fun_pressure.gd` computes eligibility and resolves once. Hook its night
effect inside `_night` immediately before final production is credited, and its
party effect after the combat/night-run outcome is known but before applying that
outcome to people and loot. Existing room-push accidents still resolve once; do not
count one incident twice. Keep per-moment caps and injury mitigation distinct.

## 4. Emergency levers with a visible bill

These are temporary actions, distinct from permanent laws in `data/laws.json`.
One emergency activation per week; no identical lever for 3 weeks; no more than two
unresolved emergency debts. One activation replaces a normal station decision.
The confirmation includes the exact due week, affected room/person and costs.

| Lever | Immediate relief | Certain delayed consequence | Bounds |
| --- | --- | --- | --- |
| Overtime shift | Reuse `_apply_push` on one eligible productive room. Keep existing yield bonus and risk preview. | In W+1 add 3 discontent. Existing night accident remains the only injury roll. | Do not reapply the yield or consume a second action; show both existing incident risk and the new fatigue bill. |
| Ration cut | Reduce THIS night's positive food consumption by 20%, rounding the saving down. | W+1: hope -2 and discontent +3. W+2: discontent +2. | At most 6 food saved; requires >=5 projected consumption; no stacking with a law already reducing consumption. Food cannot be created. |
| Forced salvage | Gain 6 materials now; assign one eligible free resident for the current night. | W+1: discontent +4; resident remains away until W+2 dawn. | Requires a free, healthy, non-councillor adult not already on an order; no blueprint, no death roll, no double staff assignment. |

Use new `data/fun_emergencies.json` and `sim/fun_emergencies.gd`. The overtime lever
must decorate the existing action, not introduce a second route that bypasses push
history. `ui/station.gd` renders them beside station actions. Reuse `sim/week_forecast.gd`
and the existing ticker for debt due dates. Forced-salvage returns use existing person
absence handling, with one owner responsible for decrementing it each week.

Define activation at week W before `_night`; debt applies exactly at `_dawn_after_orders`
of W+1/W+2 after normal week increment, before the new choice. Due debt precedes relief
from new activations. Persist `applied` receipt IDs; duplicate load/open never charges twice.
If a run ends before the due week, show the unresolved obligation in its chronicle,
without artificially extending the campaign or altering an ending condition.

## 5. Push-your-luck expeditions

Extend P74 Night Runs, not the old military/tunnel `expedition` dictionary. Keep raid
intel 2, Listening Post utility, existing site danger and runner-pack restrictions.
No extra trip or staff resource. One active depth trip per player, maximum depth 3.
Choosing Extract/Push is the next decision on the existing run card, not a parallel
modal. A depth choice replaces that week's generic minor dawn event.

Depth 1 uses the existing night-run result and current site yield. On success, hold
the earned cargo in the trip record instead of crediting it to stock; expose Extract.
On an existing failure, resolve that failure and return through the current run path;
do not add a push roll. No blueprint or bonus intel on merely arriving.

| Decision after a successful step | Expected outcome shown before clicking |
| --- | --- |
| Extract now | Bank all held cargo subject to existing capacity; return crew; no additional danger roll. |
| Push to depth 2 | Stay away one extra week. Next dawn 25% encounter chance; +2 common cargo units on safe completion; 20% chance of one blueprint. |
| Push to depth 3 | Stay away one more week. Next dawn 45% encounter chance; +3 common cargo units; 35% chance of one blueprint if none earned; +1 intel to this site, capped by the existing site intel limit. |

Danger adjustment: add 10 percentage points per site danger above 1, cap encounter
chance at 65%. A staffed Listening Post subtracts 10 points (floor 15%) and reveals
the exact threat text; without it still show the numerical chance and possible losses.
Listening never changes displayed odds without changing the resolver identically.

For NEW depth encounters use one of three explicitly previewed results: 50% retreat
losing half unbanked common cargo (floor units retained), 35% one new injury plus half
common cargo retained, 15% lose all common cargo and one new injury. No new instant
death or capture roll in this first increment. Lose unbanked blueprint on any encounter;
already banked stock is untouchable. Apply pressure mitigation once afterwards.

Blueprint odds: conditional on completing the depth safely. At most one blueprint
per trip, even if both depth rolls qualify. Capped pack capacity includes a blueprint
at 3 units, matching medkit weight. Explicit cargo-selection screen discards overflow
before return; blueprint is never silently dropped. Common cargo gains follow the
site's existing food/material priorities and can never exceed capacity after packing.
Cancel before dispatch costs nothing; there is no teleporting the crew home after
choosing Push. A save at the decision contains held cargo and the committed outcome.

Modify `sim/night_runs.gd`, `data/night_runs.json`, `data/sites.json` and the existing
run card in `ui/station.gd`. Put added constants in `data/fun_balance.json`. Add
`sim/check_fun_expeditions.gd` covering extraction, both depth transitions, Listening
Post parity, overflow, unavailable crew, duplicate resolve and one-blueprint cap.

Integration detail: P74 stores state under `game.flags["night_runs"]`, including its
own `rng`, `active`, site `intel` (0–3), and `recover`. Its `dawn()` currently clears
`active` and returns crew; `apply_choice()` marks `granted` before `_grant()`. Enabled
depth trips must intercept that lifecycle before crew clear/loot grant, retaining the
same crew reservation until extraction. `fun.trip` owns depth/cargo; P74 `active` owns
the runner reservation, cross-validated on load. Do not let both resolvers grant loot
or return the same runner. The existing P74 RNG owns depth-1 results; only the new
`fun_rng` owns new depth and pressure rolls. Stamp site depletion once on final return.

## 6. Cliffhanger dawn without notification clutter

Every nonterminal week transition gets one compact, truthful forward-looking line.
Priority: due debt next week > player-confirmed deeper trip > scheduled seasonal
threat within 2 weeks > unresolved known signal > optional room or salvage goal.
When no concrete danger exists, use a genuine opportunity, never invent a hostile
event that the simulation will not deliver. Final dawn gets an ending receipt instead.

Keep the existing `_pick_dawn_soft_chip` rumor/border/rail arbitration unchanged.
This hook is a row in the existing dawn report from `data/feel.json`, not a competing
soft chip, banner, pop-up or sound queue. Only one short VO can play, after mandatory
event speech; subtitle remains readable when audio is unavailable or disabled.
Stable priority then source ID determines ties. Showing a card, changing language,
opening the map and resizing must not choose a new line or roll the simulation.

Use `sim/fun_director.gd` to build `{id, source_id, due_week, text_key}` once per
transition; `ui/station.gd` renders it through existing dawn layout. Acknowledge after
successful presentation, not during projection. Hook is persisted before autosave.
Only active language text is shown. Reduced motion and skip VO must work.

## 7. Deterministic persistence and compatibility

Ship opening/pressure/emergencies/depth behind one per-run `fun.enabled` flag.
Current handoff does not change `SAVE_SCHEMA` or production data. Implementation
proposes schema 28 ONLY if 27 is still the integration base; otherwise reserve the
next free schema after rebasing. New games enable the feature in its release build;
migrations keep legacy runs disabled, with no retroactive onboarding or debt.

Proposed persisted payload in `Game.PERSIST`:

```text
fun = {
  version: 1, enabled: bool, opening: {...},
  emergency_week: int, emergency_used: {lever_id: week},
  debts: [{id, kind, due_week, payload, applied}],
  pressure_last_week: int, pressure_dispatches: [id],
  pressure_result: {id, person_id, kind, effect, applied},
  trip: {id, site_id, crew_ids, depth, due_week, cargo,
         blueprint_earned, committed_result, phase},
  dawn_hook: {week, id, source_id, due_week, acknowledged},
  next_id: int
}
```

Add a dedicated `fun_rng` to `RNG_KEYS`, initialized with `seed XOR 0x46554E`.
Mirror existing RNG-state serialization exactly, with no float conversion. Do not
consume `rng`, `net_rng`, `check_rng`, `story_rng` or `crunch_rng` for new features.
In disabled runs, consume zero new RNG draws. Previews use detached data and zero
draws. Activation commits once to a monotonically allocated ID. Persist each result
before presentation. Feature RNG consumption order: due depth trip, due pressure,
new opening if any; fixed sorted ID order for ties. Text selection is by stored ID.

Validate staged state before mutating the live game: bounded integer depths/weeks,
nonnegative cargo, known enum/room/person/site IDs, no duplicate debts/crew, no
resident simultaneously away and staffed, unique receipt IDs, and bounded arrays.
Malformed schema 28 state must fail atomically rather than silently reroll. Migration
tests must cover every prior schema including both historical schema 27 shapes.
When switching locale mid-trip, the chosen ID/effect/RNG/stock must remain identical.

## 8. Balance and test reconciliation

Three different assertions currently coexist:

- `sim/bot_run.gd`: careful 60-seed loss band 15–30% (9–18 runs), earliest loss W15.
- `sim/check_marks_kit.gd`: P87 baseline 20/60 and per-seed master hashes; current
  source checks schema 27 even though its header still mentions schema 18.
- `sim/check_balance.gd`: 30-seed profiles, careful loss count 3–11, >=28/30 seeds
  passing shortage/population/food rules, plus red/white skill-check corridors.

20/60 is 33.3%: it passes a 15–35% target and fails 30%, without any code regression.
The 30-seed resource gate is a separate question, not explained away by that mismatch.
Fresh measurements on `e97db72` reproduce 20/30 careful seeds meeting the resource
envelope. Population 72–74, food medians 5.3–5.6, and shortage weeks 4 or 6 account
for the misses on seeds 7, 15, 17, 22–26, 29 and 30. Expander and follower each pass
30/30. Careful loses 10/30, expander 11/30, follower 6/30; all three loss-count gates
pass. The failure is the careful resource envelope, not the 30-seed loss count.
The fresh 60-seed run reports careful 20/60 (first loss W19), expander 30/60 (W29),
follower 13/60 (W24). P87 still matches all 60 recorded seed outcome hashes. Logs:
`build/fun-check_balance.out.log`, `build/fun-bot_run.out.log`, and
`build/fun-check_marks_kit.out.log`. These are measured baseline findings, not new tuning.
Careful's intentional skipped actions also conflict with old fixtures setting audit=true.
Do not weaken production checks or change cough/growth merely to erase old failures.

Chosen design targets for the new standard campaign:

| Metric | Acceptance target and interpretation |
| --- | --- |
| Legacy disabled runs | Exact current-base state and RNG equality for seeds 1–60. Store a fresh schema-27 reference; do not reuse an old P87 full-state hash blindly. |
| Standard careful, seeds 1–60 | 9–21 losses inclusive (15–35%); no mandatory opening loss; first avoidable terminal loss >=W15 for the fixed reference bot. |
| Validation seeds 61–120 | 9–21 losses independently; do not tune using these seeds after freezing the tuning cohort. |
| Bootstrap safety | Seeds 1–300 and both opening branches: no unavoidable death/loss W1–3, no negative stocks, affordable fallback always exists. |
| Careful resource rules | Keep <=2 shortage weeks; among survivors population 45–70 and median food buffer 2–5 weeks; >=28/30 passing in each of 1–30 and 31–60 remains the initial goal. Diagnose growth and bot purchase timing first if incompatible. |
| Expander/follower | Retain existing shortage, hope and skill-check bands from `check_balance`; measure new loss counts before altering their existing ceilings. |
| Pressure | Exact 10/30/60 boundary tests; empirical rates near configured weights over 10,000 isolated seeded rolls, tolerance ±2 points. No effect on disabled legacy RNG. |
| Depth risk | Exact preview/resolver odds; 100% cargo retained on extraction; <=1 blueprint per trip; no added death from the new encounter table. |
| Emergency debt | Relief and each bill applied exactly once across every save boundary; no free ration food or duplicate shift yield. |

Implement shared target definitions in new `sim/balance_targets.gd` and corresponding
audit documentation, used by `bot_run`, `check_balance` and new feature gates. Separate
legacy state equivalence from standard-enabled balance. Only then retire obsolete
pack-specific loss assertions, with per-seed evidence attached. Do not rubber-stamp
new hashes after a simulation drift. `check_pressure_rings` requires rendered coverage;
headless logic results are not a screenshot pass.

Bot changes in `sim/bot.gd`: explicit legacy and fun-enabled policies. Careful extracts
at depth 1, uses emergency only to prevent a projected shortfall and budgets the bill;
expander pushes depth 2 with two-week reserves; a new test-only risk-taker reaches
depth 3. All must pay debts and resolve held cards before End Week. Keep intended
idle weeks out of strict two-decision audits, not out of resource/integrity checks.

## 9. Implementation packets and acceptance

1. **Baseline and contracts:** record current hashes, reconcile target source, add
   schema migration, feature flag and dedicated RNG. `check_save` must pass before content.
2. **Opening and emergency bills:** add JSON catalog validation, one-card scheduling,
   forecast and exact receipts. Add `check_fun_opening` and `check_fun_emergencies`.
3. **Depth loop:** add trip state, truthful preview, cargo and extraction UI. Add
   `check_fun_expeditions`; extend `check_night_runs`, `check_party_away`, `check_listening`.
4. **Pressure and dawn hook:** add isolated rolls, mitigation and one-row presentation.
   Add `check_fun_pressure` and `check_fun_dawn`; extend `check_feel`, `check_card_lines`,
   `check_notice_layout`, `check_decision_receipts`, `check_keep_the_lights`.
5. **VO integration after text acceptance:** validate this manifest; generate only on
   explicit authorization; transcode/import; build `data/vo/fun_upgrade.json` using
   `sim/voice.gd`'s `{id,type,en,ru,audio_en,audio_ru}` format. Add a trigger adapter;
   invented manifest trigger IDs are contracts, not existing engine signals.

Required save checkpoints: before choice, after payment, before bill, after bill,
before depth roll, after commitment, before cargo packing, after extraction, before
pressure receipt, after receipt and at ending. Resume must equal uninterrupted state
and subsequent RNG on every checkpoint. Repeat EN/RU, reopen cards twice, resize,
toggle motion and disable VO. UI work must not mutate projection or simulation.

Playtest acceptance: at least 8/10 new players identify a concrete next-week obligation
without prompting; at least 7/10 complete W3 without help; median first meaningful
choice <2 minutes and W3 depth offer <15 minutes. Treat these as hypotheses to measure,
not evidence of a commercial hit. Instrument local opt-in logs only via `sim/playtest_log.gd`:
`fun_choice`, `fun_debt_paid`, `fun_depth_extract`, `fun_depth_push`, `fun_pressure` with
week, stable IDs and numerical stakes; no player text, identity, online telemetry or API key.

## 10. VO production handoff

`audio/vo_manifest.json` contains 48 bilingual cues. IDs and trigger keys are stable.
All spoken strings avoid ASCII hyphens and Unicode dash punctuation. Voice settings
are audition preferences; no provider voice ID is selected and no API request is
authorized. Resolve approved EN/RU voice IDs outside the manifest. Never copy secrets
into source, logs, generated metadata or command arguments.

Run `python tools/validate_vo_manifest.py` before production. `audio/README.md`
defines adapter mapping, trigger deduplication, delivery and runtime fallback.
No feature implementation or balance tuning is included in this specification patch.

## 11. Handoff verification on the synced workspace

| Check | Result |
| --- | --- |
| Repository sync | Fetched origin and pulled master with fast-forward only, `b6f4af3` to `e97db72`. |
| Local preservation | Named stash `codex preservation before fun-upgrade audit 2026-11-15` retained. All 2,345 stashed untracked paths present after restore. One breach-cost label conflict resolved with the current `_hold_label` helper and local expand-width setting. Restored changes returned to unstaged state. |
| Secret protection | `.env` and `.env.*` ignored, `.env.example` excepted; both export-credential locations and `audio/.vo_cache.json` ignored. Extra local Git exclude rules retained as defense during restore. No protected secret file tracked or staged; no secret contents read. |
| Import | Headless Godot import exits 0 after sync and conflict resolution. |
| Existing text | `check_audience` passes. It validates existing game copy; the separate manifest validator covers the new VO authoring file. |
| Saves | Fresh `check_save` passes on schema 27 with player slots untouched. |
| P87 equivalence | `check_marks_kit` passes, 60/60 recorded seed outcome hashes match. |
| Existing balance | `bot_run` fails the known 30% careful ceiling; `check_balance` fails the careful resource envelope. Their measured results are recorded above, not suppressed. |
| New authoring assets | `python tools/validate_vo_manifest.py` passes for 48 bilingual cues. Five corrupted in-memory fixtures verify rejection of ASCII hyphen, Unicode dash, duplicate ID, wrong output path and out-of-range setting. |

No paid generation, push, publish or schema bump was performed. Keep the preservation
stash until the owner has reviewed the integrated local art and code work.
