# Neighbor station events

Ten events, two for each of the five stations nearest Coney by tunnel hops. Each one shows only after you deal with that station.

- Data: `data/events_neighbors.json` (EN strings with a `ru` map, like the other event files). The catalog loads it after `events_story.json`.
- Each event is a story beat. It has `needs`, so it never enters the random pool. It shows once a run, in a free story slot.
- `needs.station` = `{"id": sid, "via": [...]}`. It holds when any listed contact is true now:
  - `deal`: at least one trade deal made with that station
  - `envoy`: its sympathy is 5 or more
  - `outpost`: the station is yours
  - `border`: it is not yours and touches your line
- They show with fun mode on and off alike. The station contact is the only gate.
- The events are not voiced.
- Gate: `sim/check_neighbor_events.gd`, in the default `tools/check.ps1` set. It checks:
  - the stations really are the five nearest
  - the shape, banners, EN and RU text, «ты» and no dashes
  - each event is closed before contact and opens on its own routes only
  - each event gates the same with fun on and off and shows once a run
  - bots meet the pack in both modes

| Station | Hops | Community | Event | Opens on | Banner |
|---|---|---|---|---|---|
| Botanic Garden (riverside) | 1 | Sisters of the Garden | nb_garden_cuttings "Cuttings, not seeds" | deal, envoy | market_food |
| | | | nb_garden_mayor "A sister for mayor" | outpost | vote |
| Atlantic Av (brickworks) | 2 | Lamplighters | nb_atlantic_lantern "The slow lantern" | deal, envoy | toll |
| | | | nb_atlantic_tax "Toll or tax" | outpost | toll_next |
| Jay St (library) | 3 | Scholars | nb_jay_clock "A clock that runs" | deal, envoy | letter |
| | | | nb_jay_lessons "Lessons on the platform" | outpost | labor |
| Aqueduct (westfield) | 3 | Closed Line (enemy, cannot be dealt with) | nb_aqueduct_wire "Wire across the tunnel" | border | dark |
| | | | nb_aqueduct_stands "The empty stands" | outpost | scrap |
| Bowling Green (eastwater) | 4 | Breathers | nb_bowling_tickets "Air by the ticket" | deal, envoy | breathers_price |
| | | | nb_bowling_filters "Who holds the filters" | outpost | clog |

The Closed Line blocks envoys and deals, so the Aqueduct pair opens when your line reaches it and when you take it.

## Balance, seeds 1-60 (2026-12-08)

| Mode | careful | expander | follower | Target |
|---|---|---|---|---|
| fun on, without the pack | 11 | 25 | 10 | |
| fun on, with the pack | 20 | 27 | 14 | careful 9-21, follower 1-32 and loses, expander 0-34 |
| fun off, without the pack | 18 | 30 | 13 | |
| fun off, with the pack | 15 | 31 | 20 | check_balance per 30 seeds: careful 3-11, expander 0-17, follower 0-16 |

Fun off by halves (1-30 / 31-60): careful 5/10, expander 14/17, follower 8/12. `check_balance` passes on both halves.
Expander sits at its ceiling on 31-60, and its red-check rate there is 47.4% (band 45-70%).

The fun-off careful baseline moved from 18 to 15, so the pins were re-pinned. That covers `BalanceTargets.LEGACY_P87_CAREFUL_LOSSES`, `BASELINE_LOST`, `LOST_SEEDS`, and the full-state hashes and RNG streams in the seed-match checks.

The bots rarely make deals by choice, so the deal and envoy cards show less for them than they will for a player. In 18 runs per mode the garden pair shows in every run. The Atlantic tax, Aqueduct wire, Jay lessons and Bowling filters cards show 4 or 5 times. The lantern, clock and tickets cards show 1 to 3 times.
