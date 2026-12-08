# First-time player audit: From One Room, 10 weeks

How: `sim/audit_first_time.gd` with fresh settings (consent unanswered, how-to unseen, hints on), English,
1600x900. The follower bot makes every choice and plays each week; a screenshot is saved whenever a new screen
shows, plus the yard each week. Screenshots go to `build/audit/before/` and `build/audit/after/` (not committed).

    godot --rendering-driver opengl3 --path . -s res://sim/audit_first_time.gd -- --out=before

Note: From One Room turns hints off until phase 5, so the goal strip under the HUD is the only guide in these
ten weeks.

## Unclear moments, in the order they came

| # | Week | What the player sees | Why it is unclear | Status |
|---|---|---|---|---|
| 1 | 1 | The yard after the prologue, with no goal strip | The strip only appeared after the first action: the prologue was still in the tree when it said it had finished | **Fixed** |
| 2 | 1 | "Build an Air Filter in an open bay" | Nothing points to which bays are open (hints are off in phase 1) | **Fixed**: open bays get a brass outline and an "Open bay" tag until the first build starts |
| 3 | 1 | Step 1 becomes "Assign a worker to the Air Filter" while it is still under construction | The room shows "1 wk"; it is not clear you can staff it yet | **Fixed**: "Finish building the Air Filter (End Week), then assign a worker." while it is being built (same for the other steps) |
| 4 | 2 | Pump, Quarantine and Emergency appear on the tool bar | Nothing introduces them; check_story_flow says advanced tools stay hidden in phase 1 | **Fixed**: each tool gets a one-line toast when it first opens ("New tool, Pump: drains flooded bays..."); Emergency shows only with fun mode on |
| 5 | 2 to 9 | "Charge due · 2 wk" chip on every card, then the toast "Charge lapsed." | Nothing explains what the charge is or what lapsing cost | **Fixed**: the chip names the charge ("Charge: <what> · 2 wk"), and the toast says "Charge lapsed: no reward this time. Nothing else is lost." |
| 6 | 3 | Relay card: "6 materials due in week 2", shown in week 3 | The due week was in the past (From One Room shows this card later than week 1) | **Fixed**: "due next week" |
| 7 | 4 to 7 | Week-start toasts ("Mark offered", "Queued in Pending") cover the start of the forecast line and the goal strip | The advice is hidden behind them | **Fixed**: toasts, the undo toast, away and sick badges start below the goal strip |
| 8 | 4, 5 | "You started keeping their moves." and "The rooms say how they are." are clipped under the goal strip | Half of the first line is cut off | **Fixed**: yard notices and map floats sit below the goal strip, and move down with it when a notice bar pushes it lower |
| 9 | 6 | Creed card: "The meeting hall is full." | From One Room has no meeting hall | **Fixed**: text no longer claims one, and says laws pass in a staffed hall |
| 10 | 7 | Belt card: "Take the belt off a workshop machine" is greyed out | No reason was shown (tooltip only); there is no workshop yet | **Fixed**: the reason now shows under a greyed choice. The card text is voiced, so it is unchanged |
| 11 | 7 | "Times Sq is losing loyalty and may flip." | The network map is still locked; the player has never heard of Times Sq | **Fixed**: loyalty warnings stay off the alert chips until the lines are unlocked |
| 12 | 5 to 10 | Goal: "Build a Workshop (8 materials)" while materials run down to 0; the forecast line repeats the same build | Nothing says where materials come from | **Fixed**: when short of materials and a pile is in the yard, the line adds "clear a pile in the yard (two people, 4 to 9 materials)" |
| 13 | 7 to 10 | "1 piles still in the yard." "Materials is gone." | Grammar | **Fixed** |
| 14 | 8 | Mandates: five long goals naming places not seen yet (Coney line, Brooklyn, the Floor), with "[ ]" as checkboxes | Too early, and the text has an em dash (RU is voiced, so it was left) | **Fixed**: in From One Room the pick waits for phase 5 (the lines open) and uses new wording without a dash; picked rows are highlighted instead of "[x]". The new RU wording is voiced in the same narrator voice |
| 15 | 9 | Laws opens with every law locked: "Needs a staffed meeting hall." | There is no hall to staff | **Fixed**: "Needs a meeting hall. Build one on a dug cell, then staff it." when none exists |
| 16 | 1 to 10 | "Address · 3 influence" button at the top right | Never explained | **Fixed**: hidden in From One Room until phase 5, then introduced by a toast: "New: Address, by the meters. Once a week a councillor speaks to everyone: influence for hope." |

The engine also logged two errors on the way, now fixed:
- the prologue's haul card was freed while its own click was still being handled;
- the undo toast's timer could fire on a toast that had already been freed.

## Top 5 fixed (before → after)

1. Goal strip on arrival: `before/008_w1_yard.png` → `after/008_w1_yard.png`
2. Relay due week: `before/012_w3_card_fun_open_w1_relay.png` → `after/012_...`
3. Why a choice is greyed: `before/020_w7_card_lamps.png` → `after/020_w7_card_lamps.png`
4. Where materials come from: `before/027_w9_yard_week9.png` → `after/027_w9_yard_week9.png`
5. Meeting hall: `before/018_w6_card_law_week6.png`, `before/026_w9_card_Laws.png` → the same files in `after/`

## Second pass: the remaining open items (2026-12-06)

The table had 9 open items (2, 3, 4, 5, 7, 8, 11, 14, 16), not 11. All 9 are fixed above. Screenshots:
`build/audit/before/` against `build/audit/after2/` (not committed).

| # | Before | After |
|---|---|---|
| 2 | `before/008_w1_yard.png` (no bay marked) | `after2/008_w1_yard.png` (outlined, tagged, drawn over the rubble art) |
| 3 | `before/009_w1_yard_week1.png` | `after2/009_w1_yard_week1.png` ("Finish building the Air Filter ...") |
| 4 | `before/013_w3_yard_week3.png` | `after2/013_w3_yard_week3.png` ("New tool, Pump: ...") |
| 7, 8 | `before/021_w7_yard_week7.png` | `after2/021_w7_yard_week7.png` (notices below the strip) |
| 11 | week 7 alert chip | no loyalty chip on any after2 screen; the chip waits for `StoryFlowUI.external_unlocked` |
| 14 | `before/022_w8_card_mandate_pick.png` | no mandate card in the first 10 weeks |
| 16 | `before/008_w1_yard.png` (Address at top right) | `after2/008_w1_yard.png` (hidden) |
