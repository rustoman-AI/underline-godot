# notes_o: EN, From One Room start, through end of week 6 (week 7 dawn card reached)
Run: EN, "From One Room" default, prologue played via New game (the opening cinematic had already auto-finished during the slow load, so I re-watched via menu Intro, which plays 2 scenes then returns to menu fast; then New game gave the 4-scene prologue).
Weeks reached: 6 complete (Week 7 dawn card o_93). Time to first frame of cinematic ~38 s after open; menu after cinematic ends (about 3 min of cinematic loop). Each headless screenshot takes ~15 s (swiftshader) so play is slow.
Headcounts: prologue s2 "our ten retreated here", s3 title "YOUR TEN SURVIVORS", "ten cold, exhausted survivors ... mechanic Mara Quill, veteran Jonah Peck, medic Ruth Adel, wire tech Nora Kim, myself, and five Coney neighbors" (=10, consistent), HUD 10/10 (o_19), first cards fine. All say ten = correct for From One Room. Air filter card (s4): "spend ten materials" fine. No "twenty-five" seen.

## Rank 1: text overflow / cut-off
[1-overflow] o_93_end | Week 7 card "A Voice on the Dead Wire": choice list cut off at bottom, only first choice "Pay for a rescue route survey" visible, the rest below the card edge (needs wheel scroll; no scroll hint) | End week 6 -> week 7 dawn
[1-overflow] o_48/o_50 (w5) | "Someone is counting" card: 4th choice "Not now" cut at the bottom edge until wheel scroll | week 5 first card
[1-overflow] o_75_pend_left | Observer panel: last line "Marks remember deeds. Clothing comes from people and places. Neither" is cut at the bottom of the screen; panel top covers the resource bar | Observer button (bottom bar) in week 6
[1-overflow] o_45/o_48 | red news chips truncated with ellipsis: "Food stores hold 2 weeks of meals if the harv…", "Food stores hold 1 week of meals if the harve…" (meaning hidden) | on every card from week 4 on
[1-overflow] o_34/o_37/o_53 | People panel header line "People: 10 · Working 10 · Free 0" is clipped by the objective banner (only lower half visible) | People button
[1-overflow] o_92_result_text | after the Queens expedition result, a text line "... in there scatters. The team carries ..." renders under/behind the bottom button bar, clipped | week 6 after "Expedition to Queens"
[1-overflow] o_17_pro_s3 | prologue scene 3: choice cards' bottom line ("Medkits ready · +2 Hope", "+4 Food · Calms discontent", "+4 Materials · +2 Power") sits right on the screen bottom edge, looks clipped | prologue scene 3
## Rank 2: overlapping UI
[2-overlap] o_30_w3_start / o_92 | bottom bar: "Pending" button overlaps the "Station view" button while the bar reflows after new buttons appear; at one moment (o_67..o_77) Pending was unclickable (click hit Station view and opened the Coney Island station art screen) and End turn silently did nothing. Settles after ~20 s / after another action | weeks 3 and 6
[2-overlap] o_53_people_w5 | "Night runs" side tab sits on top of the People panel, covering Nora Kim's room button | week 5+, People open
[2-overlap] o_52/o_59 | toast "Cable radio: The Free Exchange asks you not to buy them." plus big "Cable radio" caption box both show with the same text, and cover the Quarters/Workshop/Radio room tiles | week 5
[2-overlap] o_61_network_view | Network map: objective banner covers the "+ Council" button; "Synod of the Tunnel" and "Free Exchange" labels cut by the top edge / legend and buttons | Network
[2-overlap] o_45/o_65 | top hint toast pushes the objective banner down and the banner then overlaps the top of the scene art; toast has an x but returns each week | week 4+
[2-overlap] o_58/o_59 | top bar reflows when the Network unlocks: Hope/Discontent bars drop to a second row and an "Address 3 influence" button appears (layout jump, panels shift ~50 px) | week 5 after radio staffed
## Rank 3: wrong-language / grammar
[3-lang] o_83_end6 | "Needs 3 materials. You have 1 materials." (plural) | Nora tastes salt in the air, week 6; same in o_93 for "You have 1 materials"
[3-lang] o_10..o_18 | tofu/missing-glyph boxes: "EN [] RU" language switch, "Continue []", "[] Back", "Take the Shift · Enter Station []", "Morning news (1) []", "Decision results (2)", "[] Busy (take off other work) (10)" and the red news-chip icons are missing-glyph squares on the web build | everywhere
[3-lang] o_88_end | "Bait uses Grit. Likely." / "Compare people" fine, but card "Expedition to Queens" has no speaker line, others do (inconsistent) - minor
## Rank 4: audio
No overlap found: card voices (8.7-18 s buffers) start once per card, music beds 75 s. Nothing missing noticed on cards checked; the prologue scenes show only 20 s ambient + 75 s music buffers in the log, I could not tell if scenes 1-4 narration is voiced (no voice-length buffer matched the scenes' text length)  -> check by ear.
[4-audio?] prologue scene 1-4 | no ~10-20 s voice buffer clearly aligned with scene text; only 20 s loops | prologue
## Rank 5: loads
[5-load] open | about 38 s from open to the first cinematic frame (headless swiftshader); screenshots ~15 s each
## Rank 6: console
[6-console] after week 5 | "ERROR: Object '<Object#...>' was freed or unreferenced while a signal is being emitted from it. Try connecting to the signal using 'CONNECT_DEFERRED' ... at: ~Object (core/object/object.cpp:2324)" (twice) | around radio staffing / network
## Rank 7: unclear moments
[7-unclear] o_72/o_79 | End turn silently does nothing while a card is pending ("Pending" button lit); no message tells the player to resolve it first. Week 6 -> 7 also needed 5 End turn clicks because each end-of-week card re-appears (Nora salt card came back after "Not now" three times) | week 6
[7-unclear] o_44/o_65/o_86 | stale hint toast: "Food stores hold 2 weeks of meals if the harvest fails. Build Hydroponics on a dug cell (10 materials, 1 week)." / "Dig a cell, then build Hydroponics" shown while Hydroponics is already built and running | weeks 4-7
[7-unclear] o_30..o_33 | build menu rows grey out (no reason text except header "Building Hydroponics, ready in 1 week.") while another build runs; the objective card says "raise both rooms together by week's end" but only one can be built per week | week 2, week 3 (Radio room blocked behind Workshop)
[7-unclear] o_44 | objective "Step 4 of 4: build a Radio Room" appears while Workshop (step 3) still building; step text changes order
[7-unclear] o_43 | objective says "assign a worker/operator" but People 0 free; player must open room > "+" > "Busy (take off other work)" (o_56-o_57) - not hinted; drag-drop text in People panel only
[7-unclear] o_36 | "Charge: Keep Penn opinion from falling below -10 for three weeks · 2 wk" and "flood · 10 wk" chips on every card, never explained
[7-unclear] o_19 | top resource icons have no labels (materials, tokens, etc.), "Population 20" vs "10/10" people; Quarantine/Burn/Emergency/Charges/Salvage/Observer/Wall/Network/Night runs appear one by one with no explanation
[7-unclear] o_64 | tattoo offer "Word Knot ... a promise you kept" in week 6 with no context for which deed
[7-unclear] o_63 | Bernie Shaw: "Give materials to the Depot repair crews" button is unstyled/disabled-looking with no reason given; "Regard +20 · Useful" unexplained
[7-unclear] o_21 | "Hydroponics +0 / wk", "Air filter +0 / wk" in build list looks like it does nothing
[7-unclear] o_80_creed | "Open the Creed" (week-6 card) seemed to do nothing; the Laws panel popped up later on top of another card's result (o_90)
[7-unclear] o_25 | prologue card "Ruth's Trauma Satchel" effect "Medkits ready" - I never saw medkits; HUD Hope 62 at start
## Rank 8: unfinished-looking
[8-unfinished] o_06 | Playtest-log dialog says "a file on your computer" (known). Menu has Quit (known).
[8-unfinished] o_75 | Observer panel looks like debug UI: plain monospace, no frame, "Nothing worn" x4, "Word Knot" text box
[8-unfinished] bays labelled "1 pile still in the yard." (o_47..o_93) no explanation
## ART
[ART] o_19 | open-bay tiles are plain blue-grey brick with debris; row 1 has big empty dark cell wall tiles with tiny pick icon; fine but top row feels empty
[ART] o_58 | Hydroponics shows 4 figures in one tiny room, figures overlap each other
[ART] o_90 | Station view (Coney Island) is static art with big dim band at the bottom; no relation to the station
## Known list vs my run
"Three Strikes on the Sweating Pipe" week 4: the third choice ("Not now") was visible in my run (fit), but "Someone is counting" (w5) and "A Voice on the Dead Wire" (w7) are cut. "Chalk Map" card not seen. Prologue reads fine EN, headcount ten everywhere.
Screens: o_01..o_09 intro/menu, o_10..o_19 prologue, o_20-o_93 game.
