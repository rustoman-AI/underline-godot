# Sound effects and music: nothing generated

The ElevenLabs key lacks two permissions, so no sound or music was made and nothing in the game changed. Tried twice on 14 December 2026, both times `HTTP 401 missing_permissions`:

- `sound_generation` (room loops, stingers)
- `music_generation` (music tracks)

Enable "Sound Effects" and "Music Generation" for the key in the ElevenLabs API key settings. Credits expire on 24 December.

## Ready to run once enabled

- Room loops: 10 prompts, 3 takes each, 25 s with a 1 s crossfade, -23 LUFS, 48 kbps ogg.
- Music: calm, tension and game over, 3 takes each, 64 kbps ogg, compared with M2, M3 and M5.
- Stingers: not scripted yet. Existing cues cover week end (`end_turn`, `new_week`), event open (`card_open`) and build complete (`build_done`). Emergency and achievement have no cue of their own.

## Current room loops, measured

All are 20 s and close to -23 LUFS. The game loops them as plain repeats.

| Loop | Problem found by the check |
|---|---|
| generator, hydroponics, infirmary | none |
| air_filter | click and 7.9 dB level jump at the seam, spikes, uneven level |
| workshop | 14.9 dB level jump at the seam, spikes, uneven level |
| meeting_hall | click at the seam |
| platform | 4.8 dB level jump at the seam |
| quarters | 4.4 dB level jump at the seam |
| radio, listening_post | one dropout, uneven level |

`radio.ogg` and `listening_post.ogg` are the same file, byte for byte.

These are measurements only; nobody has listened to them for this report. The seam faults could be fixed without credits by crossfading the existing files.
