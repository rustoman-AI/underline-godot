# VO full run: report

Date: 2026-12-05. Branch: `vo-full` (texts-rewrite with the hybrid texts, plus vo-pilot). Master is untouched.

## Short version

- **514 of 523 lines re-voiced** (option b+: every event card line, event resolve, story, radio bulletin, system line and leader line, EN and RU). **9 flagged**, listed in [flagged.md](flagged.md) and playable in one go: [flagged_reel.mp3](flagged_reel.mp3) (about 2.5 min).
- **Characters: 48,478 billed** for this run, cap 60,000 (103,620 characters sent; v3 billed 0.47 per character sent). Account after the run: 54,161 of 165,035 used.
- **Rule used:** narrator and radio Natural (0.5), EN with one light tag, RU untagged; characters Creative (0.0) with one casting tag. From the pilot review, [pilot/picks.md](pilot/picks.md).
- **Checks on vo-full:** check_event_vo OK (no stale takes left), check_slice OK, check_leader_vo OK. bot_run fails on careful losses. The failure comes from the game state on master, not from the voice run (details below). check_narrative is not on any branch; it only exists as uncommitted work in the main folder.
- **Balance:** report only, nothing changed. The bot fix branch changes no results at all; the starving seeds come from the careful bot spending its rare build slots on quarters and halls before food.

## 1. Pilot review

All 48 pilot takes were scored locally: whisper.cpp for words, plus a Node script for pitch and loudness spread, pace, pauses against punctuation, clipping, cut endings and silences. Winners, scores and reasons are in [pilot/picks.md](pilot/picks.md). Reels: [pilot/reel.mp3](pilot/reel.mp3) (EN and RU of each line back to back), [pilot/reel_en.mp3](pilot/reel_en.mp3), [pilot/reel_ru.mp3](pilot/reel_ru.mp3).

| Language | Rule | Pilot lines that agree |
|---|---|---|
| EN | Narrator and radio Natural with light tags; characters Creative with tags | 7 of 8 |
| RU | Narrator and radio Natural, no tags; characters Creative with tags | 5 of 8 |

A plain "EN Creative, RU Natural" fits 10 of 16; the role rule fits 12 of 16 and matches casting.md.

## 2. Full run

| Group | Lines | Re-voiced | Flagged | Voice |
|---|---|---|---|---|
| Event cards (event_vo.json) | 269 | 264 | 5 | Henry / Nester |
| Event resolves | 16 | 16 | 0 | Henry / Nester |
| System lines | 16 | 16 | 0 | Henry / Nester |
| Radio (news and cable bulletins) | 52 | 52 | 0 | Pete / Arcades |
| Stories (dossiers) | 60 | 56 | 4 | per casting.md |
| Leaders | 110 | 110 | 0 | each leader's current voice |
| **Total** | **523** | **514** | **9** | |

How each line was checked: Whisper transcript against the card text (fail when more than 20% of words are missed or 4 or more words in a row are skipped, or a tag is spoken aloud), then the audio (cut ending, silence over 1.5 s, clipping, flat pitch or loudness). 31 lines failed the first take and passed the retry (12 long silences, 16 missed or skipped words, 3 cut endings). Retry settings: tags removed and Natural stability after missed words; the paragraph pause removed after a long silence.

Files keep their names and formats (events mp3 at -21 LUFS like before, everything else Ogg at -23 LUFS, the leader gate's target). event_vo.json now holds the card text each new take says, so all event takes match their cards. Stories that passed in both languages lost their `recording_stale` mark.

Per-line log with scores, settings and the exact text sent: [full_run.tsv](full_run.tsv). Commits: one per batch of 50 lines, 12 batches, each pushed.

### Flagged lines

Full table with reasons and text: [flagged.md](flagged.md). Each keeps its old file in the game.

| Line | Lang | Why | Audio |
|---|---|---|---|
| benny_story | RU | last sentence dropped twice | [take](flagged/benny_story_ru.mp3) |
| vic_story | RU | 9 words skipped | [take](flagged/vic_story_ru.mp3) |
| chris_story | RU | last sentence dropped twice | [take](flagged/chris_story_ru.mp3) |
| fran_story | RU | 1.6 s silence (a paragraph pause; may be fine by ear) | [take](flagged/fran_story_ru.mp3) |
| evt_rumor_jay_freight_body | RU | probably a false alarm: Whisper writes "Джей-стрит" as "J-Street" | [take](flagged/evt_rumor_jay_freight_body_ru.mp3) |
| named_birth, named_death_cough, named_death_food_shortage, named_seasoned | RU | templates: placeholders read aloud | see below |

Benny, Vic and Fran stay marked stale (only one language passed), so their dossiers play no voice in either language until they are re-done. Chris was not stale: his new EN take plays, and RU keeps the old file in the old voice.

### Needs your decision

1. **Template lines.** The named-life rows (`named_*`) contain `{name}`, `{a}` and `{room}`. A recording can only read the template, so the takes say "name" or "room" aloud. The old files did too. EN passed the check only because Whisper hears "name" as a word. Options: drop audio for these rows, or write voice-only versions without the placeholders. The list is at the bottom of flagged.md.
2. **Leaders are not in casting.md.** Each leader kept the voice their current recordings use (Matthew Schmitz, Ian Cartwell, Karina, Ryan T, Hope), the same voice in EN and RU. That keeps one voice per character, but RU leaders are not native Russian voices. If you want native RU leaders, this needs 5 casting picks and about 4,000 more billed characters.
3. **Residents share archetype voices** from casting.md: men Mark / Leonid, women Alexandra / Kari, Leo and Drew Josh / Max. Every character has one voice, but several residents sound alike.

## 3. Tests on vo-full

| Check | Result |
|---|---|
| check_event_vo | OK. EN 119 of 151 rows play, RU 149 of 151; the rest have no recording in that language (unchanged). No stale takes. |
| check_slice | OK |
| check_leader_vo | OK: 110 files decode, 6.6 to 26.3 s |
| check_narrative | Not runnable. It exists only as uncommitted work in the main folder and needs `NarrativeDirector`, which is not on any branch. |
| bot_run | FAIL: careful loses 20 of 60 (33%, gate 15-30%), expander 30 of 60. Clean master fails the same way with identical numbers (careful 20 of 60, expander 30 of 60), so this was there before the voice run. |

The run changed audio files, event_vo.json, underline_vo.json and docs only; no game code or balance data. Nothing needed fixing.

## 4. Balance (report and proposals only; nothing changed)

**Master vs balance-test-fix, seeds 31-60.** Master's bot gives exactly the same numbers as the fix branch on both seed ranges (run with the fix branch's check_balance.gd on both, so only the bot differs):

| | Seeds 1-30 | Seeds 31-60 |
|---|---|---|
| careful seeds passing | 28 of 30 (23, 30 short) | 29 of 30 (33 short) |
| careful runs lost | 10 | 10 |
| expander runs lost | 11 (gate 0-17) | **19** (gate 0-17) |
| follower runs lost | 6 | 7 |

So removing the 2-hydroponics cap changes nothing: that rule never fires, for the reason below. The expander failure on 31-60 is already on master. All 19 expander losses are revolts between weeks 29 and 38, with no shortage weeks. Something in the late game (weeks 29 to 34) pushes the expander's discontent harder than when the gate was set during the tension pass.

**Starving seeds 23, 30, 33** (careful bot, week by week):

- Week 7: a refugee group joins, population jumps from 25 to 35-39. Food output stays at 11 against a need of 12-13.
- From then on the bot has no free build slot most weeks. When one opens (around weeks 12, 16-17 and 19), `_project` spends it on quarters, the meeting hall or the radio, because those rules come before food recovery in the list. Upgrades go to the generator, quarters and workshop, never to hydroponics.
- Food sits at 0 from week 12 to 16; hope falls from 47 to 23, discontent rises past 60, and all three runs end in revolt around week 20 after a second intake at week 19.
- Power piles up unused (300 to 480 stored), so energy is not the limit.

Proposals for the bot (test harness, not game balance), for you to pick:
1. In the careful `_project`, check food recovery before quarters and the meeting hall when the food buffer is under 1.3 weeks.
2. When there is no build slot, let the careful bot upgrade hydroponics instead of quarters while food output is below need.
3. Have the careful bot decline refugee intake when food output is already below need.
4. For the expander gate: find which late events raise discontent in weeks 29-34 on seeds 31-60 before touching the corridor.

**What ul_head is.** `C:\Users\V\AppData\Local\Temp\ul_head` is an old git worktree of this repo, created Oct 17 and detached at a7e84fd ("Docs: park gear finds and workshop crafting for the guard"), 356 commits behind master. Its tracked files are almost all deleted (1,794 deletions, 677 KB left), so it is an abandoned leftover, not a build or a backup. It is safe to remove with `git worktree remove --force` on that path; I did not remove it.

## Files

- [REPORT.md](REPORT.md) (this file), [flagged.md](flagged.md), [flagged_reel.mp3](flagged_reel.mp3), [full_run.tsv](full_run.tsv)
- [pilot/picks.md](pilot/picks.md), [pilot/reel.mp3](pilot/reel.mp3)
- Temporary worktrees: `C:\Users\V\Desktop\ul_vo_full` (vo-full) and `C:\Users\V\AppData\Local\Temp\ul_bal_master` (balance runs on master, holds two zz_ diagnostic scripts, not committed anywhere).

## Update: fixes, 2026-12-05

Budget for this step: 10,000 characters. **Real spend 5,091** (read from the account balance before, inside and after every batch; 54,161 before the step). 66 lines: **65 passed, 1 flagged**.

- **Stories:** Vic and Chris RU re-voiced and pass. Vic no longer stale (both languages pass). Benny RU dropped its last sentence again, on the first take and on the retry (read paragraph by paragraph); it keeps the old file and stays stale.
- **Template lines:** the four named rows now have voice-only lines without placeholders, recorded in EN (new) and RU. The on-screen text is unchanged. The match with the card still uses the template; `Voice.spoken()` gives the subtitle the voice-only line; check_event_vo now fails any template row recorded without one. EN event takes that play: 119 to 123.
- **Leaders:** added to casting.md. EN keeps the current voices (all 55 pass, pitch spread 3.2 to 4.8 semitones). RU re-voiced with native voices: Maxim (Directorate), Marina (Synod), Pavel (Exchange), Liubava (Black Flag), and a designed voice for Bernie Shaw (Depot); 55 of 55 pass. The Depot voice has a wide pitch spread (8.4 semitones, loud delivery); worth a listen. Four leader files sat 0.6 to 0.9 dB over the loudness gate and were corrected; all 110 now sit at -23 ± 0.5 LUFS, true peak -3.3 dBFS or lower.
- **Left as decided:** Jay St rumor (Whisper false alarm), Fran (paragraph pause).

Flagged after that step: 3 lines (see the Benny retake below for the current list), [flagged.md](flagged.md), [flagged_reel.mp3](flagged_reel.mp3). Log of this step: [fix_run.tsv](fix_run.tsv).

Checks after the fixes: check_event_vo OK (EN 123, RU 149 of 151 play), check_leader_vo OK, check_slice OK.

## Update: Benny RU retake, 2026-12-05

Benny's RU story kept dropping its last sentence. Per owner decision it now has a simpler voice-only last sentence (on-screen text unchanged): «Колокольчик я сохранил. Когда-нибудь повешу его над хорошей дверью.» It is in `voice_ru` on benny_story in data/vo/underline_vo.json, and the subtitle shows it. One take, same QC: **passed** (log: [benny_retake.tsv](benny_retake.tsv)). The stale mark is cleared.

Flagged now: 2 lines, the Jay St rumor (Whisper false alarm, left by decision) and Fran's story (left for now). [flagged.md](flagged.md), [flagged_reel.mp3](flagged_reel.mp3).

Also in this step, from the merge review: the effect hints on choice labels ("(Papers +1)", "(truth fragment)") are back in EN and RU on 33 labels, with the new wording kept, and Leo is again the speaker of the knock events.

## Second run, 14 December 2026

Lines that were new or had no take after the full run: 171 takes (EN and RU), listed in [new_run.tsv](new_run.tsv). This covers the neighbor, pool, story and leader event cards, the EN lines that were still silent, and the emergency card's four advice lines (kind `lever`).

- Same casting and model as the full run; all 171 pass the local Whisper check (the Jay St rumor EN needed "Jay Street" spelled out for the take).
- Nobody has listened to them.
- Loudness: all 445 event takes are now between -23.5 and -23.0 LUFS (287 earlier ones turned down, no credits).
- Not voiced: achievements (no narrator text), and 13 follow-up cards that the game cannot reach.
