# Rooms v2 redo: gate run (branch `art-test-rooms`, NOT merged)

Takes: `incoming-art/rooms_v2_redo/` (5 rooms x 3). Measured in game with the same method as `rooms_test.md` (figure vs wall, WCAG luminance ratio). Visual sheets: `rooms_test/redo_visual/` (`sheet_<room>.png` = in-game 2x crops orig / v2 / take1-3, `pix_*.png` = 3x blow-ups of seam suspects, `ratio_maps.png` = where each take darkened the wall vs v2). Identity: `rooms_test_blind_redo.png`.

## Contrast, take vs original (1920x1080 | 1280x720)

| room | original | take1 | take2 | take3 |
|---|---|---|---|---|
| radio | 1.276 \| 1.297 | 1.574 \| 1.587 | 1.586 \| 1.676 | 1.652 \| 1.764 |
| quarters | 1.283 \| 1.288 | 1.291 \| **1.279** | 1.312 \| 1.300 | 1.350 \| 1.339 |
| generator | 1.807 \| 1.724 | 1.971 \| 1.812 | 1.992 \| 1.829 | 2.001 \| 1.838 |
| hydroponics | 1.485 \| 1.538 | **1.475 \| 1.519** | **1.479 \| 1.513** | **1.481 \| 1.514** |
| air filter | 1.480 \| 1.585 | 1.629 \| 1.713 | 1.626 \| 1.719 | 1.632 \| 1.717 |

Bold = below original. Other six rooms unchanged from `rooms_test.md` and all pass the agreed clause (>= 1.15 or within 0.02 of original).

## Visual check (2x in game, 3x blow-ups, darkening-ratio maps)
- radio take1: pass. Brick texture kept, lamp throw softened, no halo or seam. take2 flatter, take3 near-black and muddy: rejected.
- quarters take1/take2: pass (texture kept, no seam). take3 flat and muddy: rejected.
- generator take1, take2, take3: REJECT. Every take leaves a hard-edged, capsule-shaped light halo around the wall lamp (the unchanged lit patch no longer matches the darkened wall), a vertical seam where the wall panel changes behind the pipe, and a flat near-black wall with vertical streaks. Worst in take2, still there in take3.
- hydroponics: no seams. Tube and plant glow stays inside the lamps; take3 reads clearest, take1 is almost invisible.
- air filter: no seams, but the blue-grey tint on fan and duct is not perceptible at game size in any take.

## Identity at 1280x720, labels covered
Clear for all ten rooms with radio take1, quarters take2, generator take1, hydroponics take3, air filter take3. Hydroponics now has visible magenta tubes and pink-lit plants; air filter is told apart by the big fan only; radio (rack) and listening post (CRT) separate.

## Gate: NOT passed
1. Generator: numbers pass, all three takes fail the visual check.
2. Hydroponics: 0.004 to 0.025 below original on every take (v2 was already 1.48 \| 1.51).
3. Quarters: take2 or take3 pass; take1 is 0.009 under at 720p.
4. Radio, air filter: pass.
