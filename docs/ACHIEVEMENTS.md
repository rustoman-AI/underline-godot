# Achievements

20 achievements, local for now, built so Steamworks is one adapter later.

- Data: `data/achievements.json` (titles and texts in EN and RU, Steam API names, hidden flags, counter goals).
- Module: `sim/achievements.gd` (`Achievements`). Reads the game, never writes to it: no state hash or RNG stream moves.
- Saved per profile in `achievements.cfg` beside the settings file (`user://`), with the radio count and the visit flag.
- UI: `ui/achievements_ui.gd`. An unlock toast in the lower right, and an Achievements sheet in the main menu.
- The station checks the list whenever the week, the journal, read backstory pages, deals, laws, held stations, population or check results move. Radio bulletins and map visits report straight to the module.
- Gate: `sim/check_achievements.gd` (in the default `tools/check.ps1` set and in `-All`).
- Stills: `sim/shot_achievements.gd` writes `docs/review/achievements/`.

## The list

| id | EN | RU | Rule |
|---|---|---|---|
| first_room | Four Walls | Четыре стены | A room finishes building |
| first_outpost | A Flag Down the Line | Флажок на линии | Hold 2 stations (yours counts) |
| five_stations | Small Country | Маленькая страна | Hold 5 stations at once |
| survive_flood | High Water | Большая вода | The flood season ends with the run going |
| survive_cold | The Long Cold | Долгий холод | The cold season ends with the run going |
| survive_cough | Still Breathing | Ещё дышим | The cough season ends with the run going |
| win_winter | Forty Weeks | Сорок недель | Ending "The Winter Holds" (week 40) |
| win_open_door | The Open Door | Открытая дверь | Story ending open_door (hidden) |
| win_exodus | Toward the Surface | Путь наверх | Story ending exodus (hidden) |
| win_order | Order | Порядок | Story ending order (hidden) |
| steady_hands | Steady Hands | Твёрдая рука | Week 40 with discontent never above 50 |
| first_page | Before the Silence | До Тишины | One backstory page read |
| all_backstories | Everyone Has a Name | У каждого есть имя | Every backstory page read |
| radio_30 | On the Cable | На проводе | 30 different radio bulletins heard, across runs |
| first_check | Worth the Risk | Риск оправдан | A skill check passed |
| long_odds | Long Odds | Вопреки всему | A red check passed |
| first_deal | Shake on It | По рукам | A leader's deal taken |
| first_law | Written Down | Записано | A law in force besides the station's own |
| pop_40 | Full Platform | Полная платформа | 40 residents at once |
| first_visit | Go and See | Съездить и посмотреть | A station visit opened from the map |

## Hooking up Steamworks

1. Create the 20 achievements in Steamworks with the `steam_api` names from the JSON, and a stat `STAT_RADIO_HEARD` (int).
2. Write a small backend object with `unlock(api_name: String)` (calls `SetAchievement` and `StoreStats`) and, if wanted, `set_stat(api_name: String, value: int)`.
3. At startup, after Steam is up: `Achievements.backend = SteamBackend.new()` then `Achievements.sync_backend()`, which replays every unlock this profile already has.

Nothing else changes: the game, the toast and the sheet keep working from the local file.
