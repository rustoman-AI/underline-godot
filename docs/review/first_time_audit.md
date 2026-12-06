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
| 2 | 1 | "Build an Air Filter in an open bay" | Nothing points to which bays are open (hints are off in phase 1) | Open |
| 3 | 1 | Step 1 becomes "Assign a worker to the Air Filter" while it is still under construction | The room shows "1 wk"; it is not clear you can staff it yet | Open |
| 4 | 2 | Pump, Quarantine and Emergency appear on the tool bar | Nothing introduces them; check_story_flow says advanced tools stay hidden in phase 1 | Open |
| 5 | 2 to 9 | "Charge due · 2 wk" chip on every card, then the toast "Charge lapsed." | Nothing explains what the charge is or what lapsing cost | Open |
| 6 | 3 | Relay card: "6 materials due in week 2", shown in week 3 | The due week was in the past (From One Room shows this card later than week 1) | **Fixed**: "due next week" |
| 7 | 4 to 7 | Week-start toasts ("Mark offered", "Queued in Pending") cover the start of the forecast line and the goal strip | The advice is hidden behind them | Open |
| 8 | 4, 5 | "You started keeping their moves." and "The rooms say how they are." are clipped under the goal strip | Half of the first line is cut off | Open |
| 9 | 6 | Creed card: "The meeting hall is full." | From One Room has no meeting hall | **Fixed**: text no longer claims one, and says laws pass in a staffed hall |
| 10 | 7 | Belt card: "Take the belt off a workshop machine" is greyed out | No reason was shown (tooltip only); there is no workshop yet | **Fixed**: the reason now shows under a greyed choice. The card text is voiced, so it is unchanged |
| 11 | 7 | "Times Sq is losing loyalty and may flip." | The network map is still locked; the player has never heard of Times Sq | Open |
| 12 | 5 to 10 | Goal: "Build a Workshop (8 materials)" while materials run down to 0; the forecast line repeats the same build | Nothing says where materials come from | **Fixed**: when short of materials and a pile is in the yard, the line adds "clear a pile in the yard (two people, 4 to 9 materials)" |
| 13 | 7 to 10 | "1 piles still in the yard." "Materials is gone." | Grammar | **Fixed** |
| 14 | 8 | Mandates: five long goals naming places not seen yet (Coney line, Brooklyn, the Floor), with "[ ]" as checkboxes | Too early, and the text has an em dash (RU is voiced, so it was left) | Open |
| 15 | 9 | Laws opens with every law locked: "Needs a staffed meeting hall." | There is no hall to staff | **Fixed**: "Needs a meeting hall. Build one on a dug cell, then staff it." when none exists |
| 16 | 1 to 10 | "Address · 3 influence" button at the top right | Never explained | Open |

The engine also logged two errors on the way, now fixed:
- the prologue's haul card was freed while its own click was still being handled;
- the undo toast's timer could fire on a toast that had already been freed.

## Top 5 fixed (before → after)

1. Goal strip on arrival: `before/008_w1_yard.png` → `after/008_w1_yard.png`
2. Relay due week: `before/012_w3_card_fun_open_w1_relay.png` → `after/012_...`
3. Why a choice is greyed: `before/020_w7_card_lamps.png` → `after/020_w7_card_lamps.png`
4. Where materials come from: `before/027_w9_yard_week9.png` → `after/027_w9_yard_week9.png`
5. Meeting hall: `before/018_w6_card_law_week6.png`, `before/026_w9_card_Laws.png` → the same files in `after/`
