# Underline: Steam screenshots (v2, 8 December 2026)

Eight frames from master, 1920x1080, EN and RU. Files: `docs/steam/screenshots/en/` and `docs/steam/screenshots/ru/`.
The plan in `screenshot_list.md` (v1) is kept for reference; this set follows the order asked for on 8 December.

## How they were made

```
godot --rendering-driver opengl3 --path . -s res://sim/shot_steam.gd -- --lang=en
godot --rendering-driver opengl3 --path . -s res://sim/shot_steam.gd -- --lang=ru
```

- Real renderer (OpenGL), not headless. One run per language, about a minute each.
- Settings, saves, backstory read marks and logs go to `user://shot_steam`, which the script wipes at the end. Run it with its own `APPDATA` so the player profile is never read.
- Seed 1 (every new game), the `expander` bot plays the weeks. The radio draw is seeded, so EN and RU show the same bulletin.
- Hints, first-time notice plates, the voice pill and toasts are hidden: they are real UI, but they sit on top of a store frame and read as clutter.
- Two frames have a nudge, said here so nobody mistakes it for play: frame 8 lifts discontent into the warning band (the flood, the water on the lower level and the fixes in the warning are the run's own). Frame 2 opens one named check event on the current week.

## The frames, in upload order

Steam shows the first four on capsule hover, so the strongest four lead.

| # | File | What it shows | Caption idea |
|---|---|---|---|
| 1 | `01_station.png` | Week 14, the station in cross section: three levels, nine working rooms, people at work, rock and dig marks on the right, the lower level under flood water. | Hold one station. |
| 2 | `02_check_event.png` | "Expedition to Queens": the event card with its picture, three options, the resident each check would use, the skill and the odds word. | Some choices hang on one person. |
| 3 | `03_desk_map.png` | The overseer's desk: the painted city map with Coney's red territory in Brooklyn, rival territories, units on the tracks, outposts. | The city on your desk. |
| 4 | `04_radio.png` | The station with the cable radio plate open in the corner. | News comes down the cable. |
| 5 | `05_backstory.png` | Jonah Peck's dossier open on his Anecdote page, with the backstory progress bar. | Everyone had a life before. |
| 6 | `06_prologue.png` | Prologue scene 3, "The Shift That Never Ended": the survivors round the generator and the first choice. | It starts with ten people. |
| 7 | `07_station_visit.png` | A visit to Botanic Garden, a held outpost: the station picture, the Sisters of the Garden, their keeper's line, the focus buttons. | Go and see what you changed. |
| 8 | `08_crisis_revolt.png` | Week 12, flood season: the revolt warning across the top with its cause and two fixes, discontent high, food short. | Every week, something runs short. |

## Before upload

- Owner picks the final 6 to 8 and the order. Only the owner uploads to Steamworks.
- Check each frame: no hints, no debug text, no clipped text, no Latin in RU frames and no Cyrillic in EN frames, no spoilers.
- Known: in RU the prologue speaker (Inez) addresses the player with «вы». That is her line in the game, not a card; leave it.
- If a later art pass changes rooms, map or portraits, rerun the script. The frames are reproducible.
