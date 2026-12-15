# Art audit: what most needs a redraw

Nothing was generated. Items 1 to 3 come from Arthur's review of [rooms_final.png](rooms_final.png) (rooms approved). The rest are ranked by how often the player sees them and how far they sit from the new room plates.

## 1. Skyline backdrop (`assets/backdrop_station.webp`)
Flat grey-blue cut-out skyline in a different style from the rooms, filling the top third of the main screen.

![skyline](art_audit/1_skyline.png)

## 2. Empty build slots (`assets/cells/cell_rock.webp`, `cell_dug.webp`, `cell_construction.webp`)
The blue stone tile is cold against the warm rooms and its repeat is plain to see. Needs a raw, dark tunnel-rock plate in the room style, with variants so neighbours do not match.

![slots](art_audit/2_slots.png)

## 3. Bottom toolbar icons
Painted medallions, flat shapes and 24 px pixel icons sit side by side. Journal has no art at all. Observer is near-black on a dark button and looks broken.

![toolbar](art_audit/3_toolbar.png)

![icon files](art_audit/3_icon_files.png)

Paths are under `assets/icons/`. The toolbar draws icons at 32 px, so it loads the `_24` file wherever one exists.

| Button | File drawn | Source size | Style |
|---|---|---|---|
| Pump | `actions/pump.png` | 256 | painted medallion |
| Quarantine | `actions/quarantine.png` | 256 | painted medallion |
| Burn | `actions/burn_salvage.png` | 256 | painted medallion |
| Emergency (hidden until used) | `actions/lever_overtime_24.png` | 24 | pixel, blurred when scaled up |
| Power | `resources/power_24.png` | 256 | flat shape |
| People | `resources/people_24.png` | 256 | flat shape |
| Charges | `ui/blueprint_24.png`, `ui/blueprint_ready_24.png` | 24 | pixel |
| Salvage | `ui/salvage_open_24.png` | 24 | pixel |
| Journal | none: drawn in code (`ui/station.gd`, `Glyph`, "journal") | - | plain line glyph, smaller, so its caption sits higher |
| Observer | `status/obs_mark_rail_stitch_24.png` | 24 | pixel, near-black |
| Pending (hidden until used) | `status/locked_24.png` | 256 | painted, no medallion |
| Station view | `actions/station_view.png` | 256 | painted medallion |
| Wall, Network, Night runs, End turn | no icon | - | text only (`actions/end_turn.png` is not drawn) |

At 1280x720 the Observer button also runs under the Station view button, which is a layout fault, not art.

## 4. Upgrade-tier room plates (`assets/rooms/upgrades/`, 15 files)
Still the old flat blue-grey cel style, so upgrading a room turns it back into the old art. Top row: upgrade plates. Bottom row: current plates of the same rooms.

![upgrades](art_audit/1_upgrades.png)

## 5. Placeholder station pictures (`assets/hubs/`, 11 files)
One empty-tunnel template with one silhouette: clocktower, garden, harbor, library, market, observatory, oldcommand, plaza, quarry, signal, vault. Top two rows: placeholders. Bottom row: finished paintings.

![hubs](art_audit/3_hubs.png)

## 6. Resident figures (`assets/figures/`)
Flat cel cut-outs on painted rooms. They read well enough at 1080p; the weakest are the dark-jacketed ones in Quarters and Radio room. A rim light is ready on `feat/figure-contrast` (see `figures_contrast.md`).

![figures](art_audit/4_figures.png)

## 7. Flat or near-black event banners (`assets/events/`)
`the_list` has a pure white clipboard, `ending_time` a flat disc for a clock; `dark`, `ending_revolt` and `sleep` are close to black. At card size the 1440x600 banner shows as a thin strip.

![banners](art_audit/5_banners.png)

## Also worth a line

- Event art in general is very dark.
- Portraits 12 to 15 have a different ID-card border from the rest.
- Leader portraits are photoreal; resident portraits are sepia.
- Hubs `coney_island`, `southdepot`, `spring` and `cityhall` share one composition.
- `market_food` and `market_next` are the same picture.

## Not covered

- Neighbor-event cards were not screenshotted separately; they use the same card layout and existing banners.
