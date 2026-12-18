# Web polish pass, 1280x720, first-time player

Build: web_slim from master 4c1a678, served locally, headless Chromium (Playwright).
Runs: **c** = EN classic start to the end of week 12 (reached "Week 13"), **o** = EN From One Room to the end of week 6, **r** = RU From One Room to the end of week 4.
Screenshots: `c_*`, `o_*`, `r_*` here (about 260), plus `p0_*` (first manual look). Per-run notes: [notes_c.md](polish/notes_c.md), [notes_o.md](polish/notes_o.md), [notes_r.md](polish/notes_r.md).
Status: **fixed** = changed on branch `fix/polish`, **open** = listed only (why in the last column).

Not heard: no audio was listened to. "Audio" findings come from the browser's own record of which sound buffers started.

## 1. Text overflow or cut-off

| Problem | Where | Status |
|---|---|---|
| Event cards taller than 720 p push the last choices ("Not now", the third option) below the visible area; no scroll hint | c_05, c_11, c_29, c_85_b, o_93, o_48, r_60 | **fixed**: a too-tall card widens from 680 to 800 px before anything is squeezed |
| Red status chips cut at 46 characters: "Food stores hold 1 week of meals if the harve…" | every card from week 2 | **fixed**: limit 66 characters |
| Main menu: the version line fell off the bottom, the notice plate touched the edge | p0_02, r_07 | **fixed**: shorter buttons at 720 p, no Quit button on web |
| Right-edge "Night runs" tab broke into one syllable per line in RU ("Ночны / е / выход / ы") | r_48 | **fixed**: short label "Night" / «Ночь» there, full name as the tooltip |
| People panel header ("People: 10 · Working 10 · Free 0") half covered by the objective strip | r_48, o_34, o_53 | **fixed**: the panel starts below the strip |
| Envoy card (Directorate) is taller than the screen, effects text appears above and under the buttons | c_18, c_19 | **fixed** (round 2): the effects are no longer repeated under the buttons and as a second Help block |
| Dice-check option text cut at the bottom edge ("If they are spotted, people…") | c_48_b, c_60_b, c_89_b | covered by the wider card, **recheck** in the next build |
| Observer panel is taller than the screen and sits over the resource bar | r_52, o_75 | **fixed** (round 2): Close sits in the header, smaller portrait at 720p |
| Map screen: "+ Council" and the top node label sit under the objective strip | c_37, o_61, r_51 | **open** |
| After the Queens expedition a result line renders under the bottom bar | o_92 | **open** |
| Prologue scene 3: choice cards' last line sits on the bottom edge | o_17 | **open** |

## 2. Overlapping UI

| Problem | Where | Status |
|---|---|---|
| "Seasoned in the Air filter." toast covers the card title | c_54_a, c_91_b, c_105 | **fixed** (round 2): toasts move to the top bar while a card is open |
| A faded caption line is drawn behind the bottom-bar buttons | c_53_a, c_62, c_90_a | **open** |
| Bottom bar crowds from week 7: "Pending" over "Station view", labels over icons; at one moment Pending was unclickable | o_30, o_67..o_77, c_61 | **fixed** (round 2): the row is laid out again when a tool appears; Station view is an icon from ten tools |
| Duplicate "Cable radio" toast and caption box, both over rooms | o_52, o_59 | **open** |
| Tutorial bubbles cover room headers | c_10, c_15 | **open** |
| "Long Odds" toast over the Laws panel's Close row | c_52_a | **open** |
| Top bar reflows when the Network unlocks (bars drop to a second row) | o_58, o_59 | **open** |
| Mandate/ultimatum chips touch the last button | c_97_b, c_103_b | **open** |

## 3. Wrong-language strings and raw keys

| Problem | Where | Status |
|---|---|---|
| **Missing-glyph boxes** on the web build: `▸ ▾ ◂ ✓ ⚠` are in none of the four bundled fonts (desktop finds them in system fonts, a browser does not). Seen on "EN ▸ RU", "Continue ▸", "◂ Back", "Morning news (2) ▸", the red chip icon, "✓" | everywhere, EN and RU | **fixed**: replaced with `›  ‹  +  −  √  !`, which all four fonts have |
| Journal shows raw keys `fun_open_w1_relay`, `fun_open_w2_signal` | c_16, r_31 | **fixed**: the journal reads the saved title |
| Wall of the Line (RU) shows English card titles and choices ("The first paper… File it quietly in the workshop") | r_50 | **fixed** |
| People panel, Tunnel Party block (RU): English names | r_29 | **fixed** |
| "Needs 3 materials. You have 1 materials." | o_83, o_93 | **fixed** |
| "Directorate wants 24 tokens, 1 turns left" | c_105 | **fixed** |
| RU pump text "Паводка, который надо откачать, нет." | r_54 | **fixed** → «Откачивать нечего: паводка нет.» |
| RU "над Нью Йорком" (prologue and opening cards) | r_08 | **fixed** → «Нью-Йорком» |
| Chip "flood · 11 wk" with no label | c_36, o_36, r_16 | **fixed** → "Season: flood in 11 wk" / «Сезон: паводок через 11 нед.» |
| Title "Choose Mandates." has a full stop, every other title has none | c_63 | **fixed** |
| "Chalk Map on the Cable Drum" shows Mara's portrait, but Jonah speaks | c_06 | **fixed** |
| RU prologue scenes 2 and 3 address the player as «вы» (rule: narration «ты») | r_10 | **open**: the lines are recorded, a fix means re-recording (see the voice proposal) |
| RU "10 энергий", "Сжечь лом" vs button "Жечь", Стиллвелл / Стиллуэлл spelling | r_58, r_35 | **open**: taste calls, not errors |
| "Charge: Keep Penn opinion from falling below -10 for three weeks" (RU «мнению Пенна») reads oddly; "Warning flood" bare chip | c_29, c_82_b, r_16 | **open** |
| Dawn report lines read like log lines: "Sermon. The Synod speaks at Times Sq" | c_21, c_40 | **open** |
| Mandate card keeps the intro line after confirming; two Close buttons | c_65 | **open** |

## 4. Audio (from the browser's record of started buffers; not heard)

| Finding | Status |
|---|---|
| Mara's classic opening card: one 27.4 s voice buffer started with the card, none stopped it | confirmed |
| Cards open with one voice buffer each, no two voice-length buffers at once in c or o | confirmed |
| RU run: few voice buffers for about 12 cards. Several RU cards (origin cards, deep-life and station-life events) have no recording at all, see the voice inventory | **open**, goes to the voice proposal |
| Prologue scenes: a 20 s buffer starts with each scene, which fits the recorded narration; not heard | needs a listen |
| Relay card voice started 1.78 s late in c | **open**, listen |

## 5. Slow loads

| Finding | Status |
|---|---|
| About 25 to 38 s from page open to the first cinematic frame in headless software rendering (a real GPU is faster). No loading indicator while the 79 MB EN download runs | **fixed** (round 2): title art, progress bar, "Loading..." / «Загрузка...» until the first game frame |
| RU switch fetches `ru_voice.pck` (23 MB) with nothing shown | **open**: the lazy-pack "Loading voice…" state exists for backstories only |

## 6. Console

Godot printed `Object … was freed or unreferenced while a signal is being emitted` twice in each of runs o and r (around radio staffing / network). No page errors, no failed requests, nothing in run c. **Fixed** (round 2, not re-observed): panels rebuilt by their own buttons now queue their old children for freeing instead of freeing them at once.

## 7. Unclear moments (open, in rough order of cost to a new player)

- "Not now" re-showed the card on End turn. **Fixed** (round 2): a card opened by End turn says "The week ends once this is answered." and its button reads "Back to the station".
- While one build runs, every other build option goes grey with no reason (r_24, o_30), although the card says both rooms rise "together".
- A hint says "build Hydroponics" while Hydroponics exists. This is the "second one" advice, but it reads as stale (c_22, o_44, r_41).
- "Open the Creed" does nothing at once, the Laws panel appears later on top of another card (c_43, o_80).
- Dice-check cards give no result screen, only a bark and the population drop (c_61, c_90).
- "2 others waiting after this one." sits between two choice buttons (c_05).
- Build list "+0 / wk" for rooms that produce nothing until staffed (c_13, o_21, r_14).
- Top icons have no labels, tools appear one by one with no introduction (o_19).
- Card "A chain across the tunnel" seemed to carry another event's sentence: it was the previous dice check's result, shown unlabelled. **Fixed** (round 2): it now sits under a divider as "Last check: …".
- First deaths ("We lost one of ours today.") come with no cause (c_36).
- Week counter stays on the old week while the chain of week cards appears (c_28, r_16).

## 8. Looks unfinished

- Observer panel reads like debug UI: unframed monospace, "Nothing worn" seven times (r_52, o_75). **Open.**
- "1 pile still in the yard." caption on every bay (o_47..o_93). **Open.**
- Menu "Quit" and the "playtest log … file on your computer" dialog on web. **Fixed.**

## Art (list only, for the next Antigravity brief; crops in `polish/art/`)

1. The same dark-corridor card banner is reused on about ten different cards (Chalk Map, Story night, Tide at the grate, Water point, Meeting that never ended, Rust in the barrel, Empty seats): [crop](polish/art/repeated_card_banner_dark_corridor.png).
2. Hydroponics figures overlapped. **Fixed in code** (round 2): every mirrored figure was drawn one width to the right of its spot.
3. Dug, unbuilt bays drew the old blue-grey `cell_dug`. **Fixed** (round 2): they draw `cell_rock` (v3 take2) cut back into a recess. Uncut cells and the top row already drew `cell_rock`, darkened.
4. Top row is large empty dark cells with a tiny pick icon: [crop](polish/art/empty_dark_cells_top_row.png).
5. The "Station view" screen is static art with a dim band at the bottom.
6. The relay card has no speaker portrait although Mara speaks.
