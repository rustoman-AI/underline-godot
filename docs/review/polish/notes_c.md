# Polish playtest notes, run c (EN, Classic start)

Run settings: EN, web build 1280x720, Classic start. Reached "Week 13 · flood" (end of week 12 completed, no collapse/revolt). Screenshots c_01..c_105.
Time to menu: loaded within the 25-28 s open wait (cinematic, then Escape -> menu). Each UI action takes ~5 s wall-clock in the driver (not measured as game lag).
Console/network log (console.error|PAGEERROR|FAILED| 404): no hits at weeks 3, 4, 6, 10, 13. Audio: no spot-by-spot overlap check beyond __au eval at weeks 1 and 3 (2 voice buffers of 12 and 20-30 s seen, music beds 75 s; nothing obviously doubled). 124 buffers 2-29 s over the run.
Opening card in classic start reads "Twenty-five of us made it behind this welded bulkhead, boss." Matches the 25/20 counter. Good.
Known items seen again: first card choice list cut off ("Not now" half visible, c_05); Playtest-log dialog "a file on your computer" (c_02); Quit button in web menu (c_03); Chalk Map card shows speaker Mara Quill but narrates "Jonah unrolls ... his knife blade ... he warns" (c_06); week-2 card third choice below the visible area (c_11).

## Rank 1: text overflow / cut-off
[1-overflow] c_11_end_turn1 | Chip truncated with ellipsis: "Food stores hold 1 week of meals if the harve…" (also "Food stores are empty, only the harvest feeds…" in c_43, c_44, c_46, c_54, c_67 etc.; hides meaning) | week 2+, any card with the red status chip
[1-overflow] c_11_end_turn1, c_29_next, c_35_next, c_48_b, c_75, c_85_b, c_91_b | Choice list runs below the visible card area; last choice ("Not now" / third option) clipped at bottom edge ("Not now" half cut in c_29/c_85; "Send the scout..." third choice cut in c_11; "Not now" cut in c_78_b) | most 3-4 choice cards; player must wheel-scroll without any scroll hint
[1-overflow] c_48_b | Check cards: option text cut at bottom edge ("Dim the headlamps and check for an ambush through the gaps. If they are spotted, people" with 2nd line off-screen); c_60_b "Work out a mix of battery acid and diesel ... If the sums are wrong, the rack catches fire" cut | Expedition to Queens (wk6), Mold in the beds (wk7), Moles in the Vents (c_89_b)
[1-overflow] c_19_envoy_scrolled / c_18_envoy_hear | Envoy "Hear them out" panel is taller than the screen; the "Help / Cost: 8 tokens. Regard +10" block sits directly above the buttons and the effects text is duplicated twice (bullet list above AND under each button, "Hope -8 · Discontent -6 · Regard: Iron Directorate +30, The Depot -25, ..." wrapped into a narrow column under "Take the deal"). Layout shifts after scroll so a click at the first-seen button position misses | Week 3 Lionel Abelard, Week 6 Bernie Shaw
[1-overflow] c_37_network | Map: "+ Council" button top-left is cut off by the "Act I: ..." banner; "Synod of the Tunnel" node at the top is cropped by the top bar; Communards label overlaps its tooltip "Communards" | week 5, Network screen
[1-overflow] c_16_journal | Journal event rows wrap and are fine, but Details buttons not aligned; (minor)

## Rank 2: overlapping UI
[2-overlap] c_54_a, c_91_b, c_105_week13 | Achievement/"seasoned" toast "Seasoned in the Air filter." / "Seasoned in the Hydroponics." (wide dark bar) is drawn over the top-left of the event card, covering the card's "Event" tag and title ("The dead substation" unreadable in c_91_b) | week 7, 11, 13 when a room gets a seasoned perk
[2-overlap] c_52_a | Achievement toast "Long Odds" overlaps the bottom-right of the Laws panel and the "Close" button row | week 6, Laws panel open
[2-overlap] c_53_a, c_61_check, c_62_caption_bottom, c_90_a | A faded caption/subtitle line is printed over the bottom bar behind "Station view"/"Journal" buttons, text half-covered by the buttons, e.g. "lip round it through the vents." and "bomb through the grate ..." | after answering voiced cards at wk6-10
[2-overlap] c_61_check, c_63_w8 | Bottom bar: "Pending" button icon overlaps/crowds the "Station view" button; "Journal"/"Observer" labels overlap their icons (Journal label sits on icon in c_36); "Quarantine" label touches button edges (c_12) | from week 7 on, 9-10 buttons in the bar
[2-overlap] c_15_people | Tutorial tip "Open a room, then tap a name to put someone to work." covers the room headers of Workshop and Quarters at the same time as the People panel | week 2
[2-overlap] c_10_after_dig | Tutorial bubble "Tap an empty floor to build a room." covers the Platform room header/people | week 1-2
[2-overlap] c_97_b / c_105 | Mandate/Ultimatum chips sit directly under the last choice button with no gap; "Ultimatum · 2 wk" chip touches "Not now" (c_103_b) | week 12

## Rank 3: wrong-language strings / raw keys / grammar
[3-rawkey] c_16_journal | Raw keys in the Journal: "fun_open_w2_signal" and "fun_open_w1_relay" shown as entries (replace with titles/text) | Journal after week 1-2
[3-text] c_105_week13 | Duplicate stacked chips "Directorate wants 24 tokens, 2 turns left" AND "Directorate wants 24 tokens, 1 turns left" ("1 turns" is wrong plural; the two chips contradict each other) | week 13
[3-text] c_82_b | Chip "Warning flood" (bare keyword, no sentence) next to "Flood in 2 weeks." | week 10 dawn
[3-text] c_29 / c_35 etc. | Chips "Charge: Keep Penn opinion from falling below -10 for three weeks · 3 wk" / "flood · 11 wk": "Charge", "Penn" (undefined faction name) and the bare "flood · 11 wk" are jargon with no explanation | from week 1
[3-text] c_63_w8 | Title "Choose Mandates." has a trailing period; every other title has none | week 8
[3-text] c_65_after_mandate | After confirming, the card is renamed "Mandate" and repeats the intro "Pick three of five — then Confirm locks them." (stale instruction) with two Close buttons (header + body) | week 8
[3-text] c_69_b | "The Tide at the grate" etc. fine; "Tell her you do not know" fine. (no issue)

## Rank 4: audio
[4-audio] c_05_week1_start | __au after the opening card shows long buffers 20 s and 30 s and 75 s beds starting within 5 s of each other (237-264 s); could be music-bed crossfade overlap + voice; could not tell by ear. No missing-voice evidence found on the three week-1 cards (a 12 s buffer started at 313 s on the relay card with offset 1.78 s, i.e. voice joined late/cut-in). Needs ear check.
[4-audio] c_07_card3 | Relay card ("Blue Arcs in the Relay Box") has no portrait/speaker though Mara speaks; 12 s buffer started with offset 1.78 s (late start)
(no other audio verdicts: could not hear)

## Rank 5: slow loads
[5-slow] c_01_loading | ~25-28 s from open to menu (cinematic then menu), nothing blocking beyond the known cinematic. Actions ~5 s each in driver.

## Rank 6: console errors
none seen (log regex run at weeks 3, 4, 6, 10, 13).

## Rank 7: unclear moments
[7-unclear] c_05_week1_start / c_06_card2 | "2 others waiting after this one." sits between two choice buttons (it reads like it belongs to the choice above); same on c_06 ("1 other waiting after this one.")
[7-unclear] c_08_w1_main | Overcrowding is red (25/20) at start; top-left text "Overcrowding +1/wk" is the only hint; "People 8 free" and the circled "8" are unexplained
[7-unclear] c_13_build_menu | Build list shows "+0 / wk" for Hydroponics, Air filter, Generator, Workshop (reads as "this does nothing"); no "needs a dug cell" hint
[7-unclear] c_09_dig_popup, c_14, c_32 | Confirm dialogs have both a top-right "Close" and a "Back" button that do the same thing
[7-unclear] c_28/c_29 | Week counter stays "Week 3" while a chain of cards (Paper, Bait, Vic) appear; then jumps to Week 4 with no week summary; first "Dawn of week N" report only appears at week 3/6/9/10/12 (inconsistent) and its "Close" must be pressed before End turn works
[7-unclear] c_31_w4_main / c_30_w4_tattoo | Tattoo popup "2 of 3 left" ambiguous; "Accept this permanent tattoo" has no effect listed
[7-unclear] c_42_next / c_43_creed / c_52_a | "What we stand for" card: "Open the Creed" produces nothing immediately; the Laws panel pops up several actions later (after another card). "Later" and "Not now" both offered, difference unclear
[7-unclear] c_46/c_50/c_51 | "Not now" on a card does not dismiss it: pressing End turn brings the same Expedition card back; first-time player gets stuck in a loop
[7-unclear] c_61_check, c_90_a | Dice/skill check cards give no result screen: only a bark "A cot is taken." and a drop of population 27 -> 25; outcome (success/fail, who died) is not stated
[7-unclear] c_67_b | Card "A chain across the tunnel" body ends with leaked text from another event: "The growers refuse to climb into the poisoned muck. Time runs out and the mold eats a third of the crop."
[7-unclear] c_83_pump | "Pump the lower level? 8 materials and 6 power." no explanation of what pumping does or whether it helps the flood; no feedback after Confirm (c_84)
[7-unclear] c_22/c_36 | Hint line says "Build Hydroponics on a dug cell (10 materials, 1 week)" at weeks 3-12 even after two Hydroponics rooms exist and food is positive (stale hint)
[7-unclear] c_74_a | Dawn text "5 food turns in the stores" and "Next on the line: A quiet week. There is still time to mend the filter." repeats unchanged at weeks 3, 6, 9
[7-unclear] c_101_b | "Give Fran's route instead of more tokens": Fran never introduced
[7-unclear] c_36_w5_main | Bark "We lost one of ours today." with no explanation of cause; pop falls 25->23 during week 4-5 (first deaths, nothing in the report)
[7-unclear] c_07_card3 / c_06 | Card 3 (Relay) shows no portrait although Mara speaks; Chalk Map shows Mara portrait but Jonah text (known)

## Rank 8: unfinished
[8-unfinished] c_02_menu / c_03 | Quit button on web menu; Playtest log dialog "a file on your computer" (known)
[8-unfinished] c_16_journal | Raw keys "fun_open_*" in Journal (see rank 3)
[8-unfinished] c_21/c_40 | Dawn report line "Sermon. The Synod speaks at Times Sq" and "Battle. Captain Rhee takes Union Sq" read like debug/log lines with no sentence style
[8-unfinished] c_93_b etc. | Same generic header-art image reused for ~10 cards (dark corridor with hanging lamps: Chalk Map, Relay (no), Dead substation(no)...). ART: c_06_card2, c_46_next, c_69_b, c_80 etc. (Story night, Tide at the grate, Water point, Meeting that never ended, Rust in the barrel, Empty seats..)

## ART
c_06_card2, c_46_next, c_69_b, c_78_b, c_85_b, c_88_a: repeated generic "dark corridor with lamps" banner on many cards.
c_07_card3: relay card has no portrait while others show one.
