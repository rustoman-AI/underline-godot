# Sound and music pass, 14 December

Listen: [listen.mp3](listen.mp3) (3:43). Each item is the new pick, one beep, then what it replaces, then two beeps.
Loops are played across the wrap (last 6 s, then first 6 s), so a bad seam is audible at the 6 s mark of each half.

| Time | Item |
|------|------|
| 0:00 | air filter loop |
| 0:27 | workshop loop |
| 0:54 | meeting hall loop |
| 1:22 | platform loop |
| 1:49 | quarters loop |
| 2:16 | listening post loop |
| 2:44 | radio loop |
| 3:11 | week end stinger |
| 3:19 | emergency stinger |
| 3:25 | event open stinger |
| 3:31 | achievement stinger |
| 3:37 | build complete stinger |

Picks are by measurement only. Nobody has listened to them, so content faults (a voice, a tune, a wrong sound) would not show in the numbers.

## Room loops

Three takes per room, 25 s, -23 LUFS, 48 kbps.

| Loop | Old faults | New pick | Level wobble old, new (dB) | Size old, new (KB) |
|------|------------|----------|----------------------------|--------------------|
| air_filter | click and 7.9 dB jump at seam, 14 spikes | take 2 | 8.5, 0.8 | 415, 130 |
| workshop | 14.9 dB jump at seam, 9 spikes | take 3 | 7.4, 0.6 | 418, 142 |
| meeting_hall | click at seam | take 2 | 1.2, 0.8 | 419, 139 |
| platform | 4.8 dB jump at seam | take 1, wrap moved to a quiet point | 2.4, 0.9 | 380, 116 |
| quarters | 4.4 dB jump at seam | take 2 | 3.6, 0.8 | 413, 138 |
| listening_post | dropout; same file as radio | take 2, now its own loop | 4.4, 2.4 | 372, 103 |
| radio | dropout | take 1 | 4.4, 0.4 | 372, 125 |

None of the seven new loops trips a fault check. **Kept:** generator, hydroponics, infirmary. Their current loops have no faults, so no take clearly beats them.

## Stingers

| Stinger | Plays when | Take | Replaces |
|---------|------------|------|----------|
| week end | dawn of a new week | 2 | new_week.ogg |
| emergency | an emergency lever is confirmed | 3 | nothing (the confirm click still plays) |
| event open | an event card opens | 1 | the card_open sound, for events only |
| achievement | an achievement unlocks | 2 | the confirm sound |
| build complete | a room finishes | 2 | build_done.ogg |

Each is level-matched to the sound it replaces.

## Music: nothing replaced

Three takes each of calm, tension and game over. None clearly beats the current track.

| Track | Level wobble: current, takes (dB) | Note |
|-------|-----------------------------------|------|
| calm | 4.3; 11.3, 4.9, 8.2 | takes 1 and 3 have silent seconds |
| tension | 3.7; 4.6, 12.5, 4.6 | the current loop's ends match far better (4.9 dB against 22 to 41) |
| game over | 7.3; 20.2, 14.0, 9.3 | takes 1 and 2 are mostly silence |

The best take of each is in [music_candidates.mp3](music_candidates.mp3) (20 s each: calm, tension, game over) in case your ear disagrees.

# Crowd murmur and event stingers

## Crowd loops

[listen_walla.mp3](listen_walla.mp3): room loop with the crowd, one beep, the room loop alone (what plays today), two beeps.
Order: meeting hall 1, 2, 3, then platform 1, 2, 3.

| Room | Level | Heard from | Take | Level wobble (dB) |
|------|-------|------------|------|-------------------|
| meeting hall | 1, 2, 3 | 1, 2, 3+ crew | 2, 1, 1 | 3.4, 1.2, 0.9 |
| platform | 1, 2, 3 | 1-3, 4-8, 9+ crew and waiting residents | 2, 2, 3 | 0.7, 0.9, 0.4 |

All six pass the room-loop seam checks. A local speech-to-text pass found no words in any take.

## Event stingers

[listen_event_stingers.mp3](listen_event_stingers.mp3): category stinger, one beep, the generic event-open sound, two beeps.
Order: danger, politics, neighbor, good news. Takes 1, 1, 2, 2, level-matched to the generic one.
Events have no category field, so the game goes by event id (`Sound.EVENT_CUES`); unlisted events keep the generic sound.

Picked by measurement only; nobody has listened to them.

# Radio bulletins, backstories, library sounds

- **Bulletins:** 20, EN and RU, radio voices (Pete, Arcades). Text and conditions in docs/vo/radio_news.md.
- **Backstories:** all 150 pages of data/backstories.json, EN and RU. A page is read when it is opened in the dossier, and only while the recording matches the text. Generated newcomers have none. Old Man Coney's "nostalgia" EN is flatter than the voice check likes; the words are right.
- **Library sounds:** [listen_library.mp3](listen_library.mp3): new sound, one beep, what it replaces, two beeps. Pin on station select (was map click), paper on opening a dossier, stamp on law and audience orders, route on a trade order, train on supply and recall orders (all three were the plain confirm).

# Hero line retakes

30 lines the player hears most (prologue, week one, emergencies, endings), EN and RU, three new takes each with stronger direction.
A new take replaced the current one only if every word was there and either the current one had dropped words, or the pitch moved at least 35% more at the same pace.
[listen_hero.mp3](listen_hero.mp3): new take, one beep, old take, two beeps.

| Time | Line | Why replaced |
|---|---|---|
| 0:00 | prologue_s1_surface ru | old take skipped words |
| 1:19 | prologue_s2_stillwell en | old take skipped words |
| 3:08 | prologue_s3_survivors en | old take skipped words |
| 4:31 | fun_short_air en | livelier delivery |
| 4:40 | end_hope ru | livelier delivery |

The other takes were kept. Pitch movement is a stand-in for liveliness, not proof of a better read.
