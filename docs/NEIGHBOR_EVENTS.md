# Neighbor station events

Ten events, two for each of the five stations nearest Coney by tunnel hops. Each one shows only after you deal with that station.

- Data: `data/events_neighbors.json` (EN strings with a `ru` map, like the other event files). The catalog loads it after `events_story.json`.
- Each event is a story beat. It has `needs`, so it never enters the random pool. It shows once a run.
- Each is marked `story_filler`. `Game._offer_story_event` draws a filler only in a week when no main story beat is open, so the pack never takes a slot from the campaign.
- `needs.station` = `{"id": sid, "via": [...]}`. It holds when any listed contact is true now:
  - `deal`: at least one trade deal made with that station
  - `envoy`: its sympathy is 5 or more
  - `outpost`: the station is yours
  - `border`: it is not yours and touches your line
- They show with fun mode on and off alike. The station contact is the only gate.
- Each card is read by the event narrator in EN and RU.
- Gate: `sim/check_neighbor_events.gd`, in the default `tools/check.ps1` set. It checks:
  - the stations really are the five nearest
  - the shape, banners, EN and RU text, «ты» and no dashes
  - each event is closed before contact and opens on its own routes only
  - each event gates the same with fun on and off and shows once a run
  - a main beat open in the same week wins the slot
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

## Balance, seeds 1-60 (2026-12-08, final numbers)

Each count comes from the gate's own run order, because results depend on run order inside one process.

| Gate | careful | expander | follower | Band |
|---|---|---|---|---|
| check_balance, seeds 1-30 (fun off) | 9 | 10 | 6 | 3-11 / 0-17 / 0-16 |
| check_balance, seeds 31-60 (fun off) | 10 | 17 | 7 | same |
| fun on, seeds 1-60 | 17 | 24 | 10 | 9-21 / 0-34 / 1-32 and must lose |
| fun off, seeds 1-60 (seed-match checks) | 19 | | | was 18 without the pack |

check_book_of_laws, seeds 1-60, fun off: careful 19, watch 9, chapel 11, market 13 (band 9-21). Without the pack: 18, 12, 12, 12.
st1_dosimeter shows in 27 of 30 runs (needs 75%).

How the gifts were set:
- The creed bots meet only the garden pair. They always take the hope choice: "Ask a sister to come and teach" and "Sign the letter".
- Their losses swung on those two choices. With food on the cuttings card they fell to 4-6.
- Final garden numbers:
  - Cuttings: crew = hope +1, discontent +1; teacher = influence -2, hope +1, discontent +1, Synod +2; return = influence +1.
  - Mayor: sign costs 1 food (the runner's rations, now in the card text), hope +1, Directorate -3.
- Food and air rewards elsewhere were roughly halved:
  - Atlantic share: food 2
  - Aqueduct stands: share food 3, read food 2, burn food 2 and materials 1
  - Bowling tickets: use air 2, save air 1
  - Bowling filters: write air 2, mechanic air 3, take air 3

The fun-off careful baseline moved from 18 to 19, so the pins were re-pinned. That covers `BalanceTargets.LEGACY_P87_CAREFUL_LOSSES`, `BASELINE_LOST`, `LOST_SEEDS`, and the full-state hashes and RNG streams in the seed-match checks.
