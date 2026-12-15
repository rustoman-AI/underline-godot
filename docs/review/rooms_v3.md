# Rooms v3: gate and proposed picks

Nothing is merged. Sheet: [rooms_v3_picks.png](rooms_v3_picks.png) (base room and pick side by side, 1920x1080 crops, rim light on).

## Picks

| Plate | Pick | Why | Contrast 1280: base, old upgrade, pick |
|---|---|---|---|
| quarters tier 1 | take1 | Adds a cot and bedding; room otherwise untouched. | 2.20, 1.38, 2.32 |
| quarters tier 2 | take3 | Keeps the hanging blanket and adds bunk curtains, so it reads as the same room. | 2.20, 1.49, 2.17 |
| workshop tier 1 | take1 | Drill rack and press; the same rack carries into all tier 2 takes. | 1.99, 1.07, 2.08 |
| workshop tier 2 | take1 | Grinder, plates and gas cylinders on top of tier 1. | 1.99, 1.14, 2.21 |
| hydroponics tier 1 | take1 | Keeps the dome lamps of the base room, now in pairs. | 2.45, 1.32, 2.55 |
| hydroponics tier 2 | take3 | The tank in front of the barrel is the one new thing you can see at game size. | 2.45, 1.31, 2.56 |
| air_filter tier 1 | take1 | Its two tanks are the same ones tier 2 has. | 2.45, 1.13, 2.80 |
| air_filter tier 2 | take1 | Gauges side by side; the three are otherwise near identical. | 2.45, 1.16, 2.82 |
| generator tier 1 | take3 | The copper coil is the most visible of the three. | 2.18, 1.43, 2.22 |
| generator tier 2 | take1 | The largest control panel; reads as an upgrade and has the best contrast. | 2.18, 1.50, 2.38 |
| infirmary tier 1 | take1 | Dimmest of the curtain windows, and the red cross stays clear. | 2.06, 1.01, 2.28 |
| meeting_hall tier 1 | take3 | Larger lectern, highest contrast. | 2.48, 1.10, 2.61 |
| radio tier 1 | take2 | The banded pipe is the most visible addition. | 2.45, 1.40, 2.49 |
| listening_post tier 1 | take2 | The cable bundle is the only addition that shows at game size. | 2.16, 2.02, 2.25 |
| listening_post tier 2 | take1 | Highest contrast; reels and pipe stack read. | 2.16, 2.02, 2.41 |
| cell_rock | reject all as drawn | All three repeat visibly; see below. | - |
| backdrop_station | take2 | The only one that shows a ruined city, and the darkest, so the rooms stay in front. | - |

## Gate

- **Contrast:** every new take matches the base room or beats it, within about 0.1 at worst. All are far above the old upgraded plates, mostly 1.0 to 1.5.
- **Same room:** camera, wall and palette hold in all 45 takes.
- **Washes, text, figures in the art, halos, seams inside a plate:** none seen. Brightness and colour stay close to the base; the air filter takes are slightly darker and cooler.

## Flags: takes that change the room, not only add to it

- **Air filter, all six:** the cloth filter panel becomes a metal grille and the fan gets a cage.
- **Hydroponics tier 2, all three:** the dome grow lamps become strip lamps.
- **Generator tier 2, all three:** the jerry cans are gone.
- **Infirmary, all three:** a window-like pane hangs on the curtain. Take2 also hides most of the bed.

Small upgrades, hard to see at game size: radio, meeting hall, listening post tier 1, generator tier 1. The tier badge carries them.

## cell_rock

The game fits three rows of the tile into each cell, so every cell shows the same pattern about nine times. All three takes read as brick courses, and the current blue tile repeats the same way. Their left/right and top/bottom edges also do not meet cleanly.

[rooms_v3_rock.png](rooms_v3_rock.png) is a mock of take2 with a larger tile shifted and mirrored per cell. It no longer repeats visibly, but it needs a code change and it makes the rock much bolder. Take2 also has a pipe stub that would recur. I would try that change before asking for new art.

In game I saw four adjacent empty cells (the start screen has no empty row of six); the six-cell row is the mock.

## backdrop_station

Take1 and take3 show an intact city, which does not fit a surface that stopped answering. Take3 is the calmest if you prefer that to the ruins. At 1280x720 the backdrop is almost fully behind the top bar.

Capture script: [rooms_v3_gate.gd.txt](rooms_v3_gate.gd.txt).

## Merged

All proposed picks above are installed as the upgrade plates (1024x640), the backdrop is take2, and cell_rock is take2 drawn with a per-cell mirror and sideways offset (seeded from the cell position). Rim light: idle figures neutral, thin, low opacity; working figures a thin warm rim ([rim_idle_vs_working.png](rim_idle_vs_working.png), 1280x720, 100%). Next round of plates: docs/briefs/art_upgrades_v4.txt.
