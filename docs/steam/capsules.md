# Underline: Steam capsule and library art

Sizes are the ones Steamworks asks for as of late 2026. Check each against the Steamworks upload page before making final art; Valve changes them from time to time. Art briefs for the painter live in `docs/briefs/art_steam_capsules.txt`.

Common rules:
- The game's logo must be readable on every store capsule (header, small, main, vertical). Library art has its own rules below.
- No review quotes, award badges, "sale" text or other marketing text on capsules. Steam rejects them.
- Key art, not screenshots. The look: the station in warm lamp light against dark rock, the dark set of faces, nobody smiling.
- Same key art across sizes, recomposed for each shape, not just scaled.

## Store capsules

| Asset | Size (px) | Where Steam shows it | What it should show |
|---|---|---|---|
| Header capsule | 920 x 430 | Top of the store page, "recommended" lists, bundles | The station cross section in lamp light, cropped to the platform level, logo across the upper third. |
| Small capsule | 462 x 174 | Search results, top sellers, lists | Logo only over a dark rock texture with one warm lamp. Must read at 120 px wide, so no figures. |
| Main capsule | 1232 x 706 | Front page carousel | The full key art: the station cut open, three levels, small figures at work, the dark surface above with the skyline. Logo lower left. |
| Vertical capsule | 748 x 896 | Seasonal sales and some front page spots | The station stacked vertically: surface ruin at the top, platform in the middle, dig face at the bottom. Logo at the top. |
| Page background | 1438 x 810 | Behind the store page (optional) | Dark rock and faint tunnel lines, very low contrast. No logo, no figures. Steam tints it. |

## Library assets

| Asset | Size (px) | Where it shows | What it should show |
|---|---|---|---|
| Library capsule | 600 x 900 | The player's library grid | Same composition as the vertical capsule, with the logo. |
| Library header | 920 x 430 | Library lists and recent games | Same as the store header capsule. |
| Library hero | 3840 x 1240 | Top of the game's library page | Wide view of the station cross section with no logo and no text. Keep the middle 1920 x 620 free of key detail: the logo sits on top. |
| Library logo | up to 1280 x 720, transparent PNG | Laid over the hero | The Underline wordmark alone, transparent background. |

## Other images

| Asset | Size (px) | What it should show |
|---|---|---|
| Community icon | 184 x 184 | The station lamp mark from the game's icon. |
| Client icon | 32 x 32, `.ico` | Same lamp mark, simplified. |
| Event cover | 800 x 450 | One per update or event; key art crop with the event title. |
| Event header | 1920 x 622 | Wide crop of the key art for update posts. |
| Screenshots | 1920 x 1080 | `docs/steam/screenshots/` (see `screenshots.md`). |
