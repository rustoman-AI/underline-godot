# Restyled rooms: in-game test (branch `art-test-rooms`, do not merge)

All eleven `incoming-art/rooms_v2/room_<name>_v2.png` converted to `assets/rooms/room_<name>.webp` (lossy WebP q90, 1024x640 RGB). Originals are kept in `docs/review/rooms_test/orig/`, the converted files in `docs/review/rooms_test/new/`.

**Listening post scaling.** The two listening_post files went from 512x320 to 1024x640. Same 1.6 aspect, so nothing changes: `station.gd` draws room art by aspect (`_art_rect`, `_blit_room`) and `art_aspect` is read from the texture. Nothing in `ui/` hard-codes a pixel size. Verified in the captures; the plate fills its cell like the others.

**Method.** `sim/shot_rooms_test.gd` builds all 10 room types (quarters, workshop, platform, hydroponics, air filter, generator, infirmary, meeting hall, radio, listening post), staffs each to its capacity (up to 3), and screenshots the station at 1920x1080 and 1280x720, once with the old art and once with the new. It then sends everyone away and shoots the same frame bare. The difference between the two frames is the exact figure silhouette; the bare frame is the wall behind it. `docs/review/rooms_test/measure_rooms.py` does the maths (run output: `rooms_test/measurements.txt`).

Files: `rooms_test_station.png` (original vs new, both sizes), `rooms_test_rooms.png` (every room, 2x crop with residents: orig | new at 1080p, orig | new at 720p), `rooms_test_blind.png` (identity check, below).

Columns: **wall** = mean brightness (0-255) of the bare wall under the figures; **torso** = same for the upper 60% of the figures (always wall, never floor); **fig** = mean brightness of the figures; **WCAG** = luminance contrast ratio figure vs wall; **edge** = brightness step across the figure outline; **lost%** = share of figure pixels within 12/255 of the wall behind them (they vanish into it).

## Readability, 1920x1080

| room | wall o→n | torso o→n | WCAG o→n | edge o→n | lost% o→n | verdict |
|---|---|---|---|---|---|---|
| quarters | 39.5→45.1 | 39.4→49.3 | 1.28→1.12 | 20.9→14.7 | 21.0→17.8 | **worse** |
| workshop | 45.0→40.5 | 51.9→42.6 | 1.19→1.18 | 10.7→15.2 | 14.1→12.4 | better |
| platform | 28.7→33.8 | 34.9→43.8 | 2.53→2.32 | 45.0→44.9 | 10.0→10.8 | slightly lower, still strong |
| hydroponics | 38.7→36.2 | 42.6→41.7 | 1.48→1.48 | 5.4→8.9 | 18.5→17.1 | same / better |
| air filter | 45.5→40.0 | 46.5→40.6 | 1.48→1.62 | 7.8→11.8 | 18.4→19.0 | better |
| generator | 30.6→38.4 | 28.7→44.6 | 1.81→1.57 | 20.6→13.1 | 13.1→19.4 | **worse** |
| infirmary | 77.4→43.5 | 96.6→49.5 | 1.29→1.43 | 14.8→10.9 | 15.8→15.6 | **much better** (old wall was brighter than the figures) |
| meeting hall | 33.3→36.1 | 33.9→37.9 | 1.82→1.69 | 21.1→19.8 | 14.7→16.5 | slightly lower, still strong |
| radio | 48.9→56.1 | 58.6→61.4 | 1.28→1.14 | 6.5→0.3 | 13.1→23.1 | **worse** |
| listening post | 51.2→41.9 | 59.9→48.1 | 1.08→1.31 | 2.0→5.8 | 24.9→26.4 | better (old one was the weakest) |

1280x720 shows the same pattern (full numbers in `measurements.txt`): quarters 1.29→1.11, generator 1.72→1.48, radio 1.30→1.17 are worse; infirmary 1.29→1.44, listening post 1.10→1.33, air filter 1.59→1.71 are better.

### Rooms where the new version is worse
- **Radio** (worst). The wall is brighter (49→56, torso 59→61) and the figure is the same brightness (65), so contrast drops to 1.14 and the outline step falls to about zero. Almost a quarter of the figure's pixels (23%, up from 13%) match the wall.
- **Quarters.** The back wall went from 39 to 45 (torso 39→49) while the sleepers stay at 59. Ratio 1.28→1.12, outline step 21→15. The three figures stand against paler plaster and bunks.
- **Generator.** Wall behind the figures lifted from 31 to 38 (torso 29→45). Ratio 1.81→1.57, outline 21→13, lost 13%→19%. The engineer still reads, but less crisply.
- Minor: meeting hall (1.82→1.69) and platform (2.53→2.32) lose a little contrast, both still above 1.6.

No room fell below the weakest original (listening post, 1.08). Every ratio is low in absolute terms because the figures are mid-grey clothing; the new set is about even with the old overall, with infirmary and listening post the big wins.

## Identity at game size (1280x720, labels covered)

`rooms_test_blind.png` has the 10 rooms in shuffled order at 1280x720, title plates blacked out, originals on rows 1-2 and the new art on rows 3-4 in the same positions.

- **Hydroponics, air filter, generator are still told apart**, by their props: plant racks and blue barrel, the big fan, the boiler with its dial panel and jerry cans. At 1280 the shapes are large enough.
- **But the colour coding is gone.** The old set gave each its own light: purple grow-lamps (hydroponics), a teal light shaft (air filter), amber and blue boiler room (generator). In the new art the hydroponics lamps are warm white, the air filter shaft is gone, and all three are brown-grey with a yellow lamp. If a player scans the station by colour first, which the old art taught, those three now look like cousins and only the props separate them. This is the main identity cost of the restyle.
- **Radio and listening post** are the closest pair. The old ones differed (grey rack plus map vs a dark console under a warm lamp). The new radio has a bench, a rack and a wall panel in pale brick; the new listening post has a desk, a CRT and a bulb. Both are now warm-lit desks with equipment and are only separable by the rack (radio) and the monitor (listening post). They are distinguishable but less so than before.
- Quarters (bunks, hanging coat), infirmary (bed, curtain, red cross), meeting hall (red banner, benches), workshop (hoist, bench, tools) and platform (tunnel mouth, rails) all keep clear identities.

**Net:** no room became unreadable, but hydroponics, air filter and generator lost their colour signature, and radio, quarters and generator lost figure contrast. Suggested follow-ups if the set is taken forward: restore the purple lamps and the teal shaft in the v2 prompts for hydroponics and air filter; darken the back wall of radio, quarters and generator; keep infirmary, workshop (A) and listening post as they are.

## Not covered
- Listening post alt plate (shown on odd weeks while a listen is active) was converted but is not in the station shot, so it was not measured.
- Upgrade-tier art under `assets/rooms/upgrades/` is not part of this set and was not touched.
- Figures are drawn with motion off (static pose, same as the workshop test).
