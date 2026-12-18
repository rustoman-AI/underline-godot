# Unvoiced player-facing text: inventory and credit proposal (2026-12-18)

**Recorded 2026-12-18:** tiers A, B and C (29 cards, EN and RU, including "Chalk Map on the Cable Drum" and "A Voice on the Dead Wire", which the tier table below missed) and the RU trailer. Tier D waits for your OK on the new scene 3 text. 7,213 credits left after this (3,000 reserve).

Credits left: **19,659** (reserve 3,000, so **16,659** can be spent before Dec 22).

How I counted: every event card body in the catalog (events, deep-life, station-life, narrative) against the event voice table (`data/vo/event_vo.json`, 224 takes) and the older event lines. A card counts as unvoiced when no take reads its body. Leaders (110 files), stories, backstories, barks, radio bulletins, news, endings, verdicts, creed lines, rumors and mandate cards were already covered and are not listed.

## What is unvoiced

| Tier | What | Cards | EN chars | RU chars | Who sees it |
|---|---|---|---|---|---|
| A | From One Room guide cards: "Clean Air and Cold Concrete" (Mara), "Behind the Traction Locker" (Jonah), "Sparks on the Coney Gate" (Inez), and the week-7 "A Voice on the Dead Wire" | 4 | 2,203 | 2,019 | every From One Room player in their first weeks |
| B | Station and deep-life events that show up in the first weeks of a classic or later run: shoe gate, side door, frost glass, scrubbed name, twin marks, warm smell, chalk marks, silent car, mold cart, shift trade | 10 | 1,962 | 1,858 | most runs, once each |
| C | Follow-up cards that come the week after an event (lamps, refugees, clog, quarrel, preacher, smuggler, rumble, static, market, desertion, cough, leak, toll) | 13 | 2,349 | 2,148 | after the base event, so about half of all runs |
| D | RU prologue scenes 2 and 3 are recorded in «вы» but narration is «ты». Needs a text change and a re-record (RU only) | 2 | 0 | about 1,250 | every RU From One Room player |

Not worth voicing now: how-to lines (about 940 EN chars), hints (175), law blurbs (4,900), night-run text (4,200). They are read on a panel, not on a card.

## Cost

I do not have a clean per-character number. The last three takes used about 0.44 credit per character, the bark batch about 0.3, and the account counter lags. For a safe plan I use **1.0 credit per character** and add 15% for retakes.

| Plan | Chars (EN + RU) | Safe estimate | Likely (at 0.45) |
|---|---|---|---|
| A | 4,222 | 5,000 | 2,200 |
| A + B | 8,042 | 9,300 | 4,100 |
| A + B + D | about 9,300 | 10,700 | 4,700 |
| A + B + C + D | about 13,800 | 15,900 | 7,000 |

Everything fits under the 16,659 limit at the safe rate.

## Proposal

1. **A, B and D first** (about 10,700 credits at the safe rate). They are the cards a new player sees in the first hour.
2. **C if credits remain** after A, B, D and the speech check. At the safe rate the whole plan still ends with about 750 credits above the reserve.
3. Voices stay as they are: card bodies in Henry (EN) and Nester Surovy (RU), Mara's classic opening card in her own voice, the RU prologue lines in the voices already used for those scenes.
4. Same checks as before: speech check on every take, one retry, flagged takes listed, check_event_vo, loudness -21 LUFS for event takes.
5. Web size: the full plan adds about 1.4 MB to the EN download (32 kbps) and about the same inside the RU pack, inside the +3 MB limit. Tiers A, B and D alone add about 0.9 MB.
6. RU wording for D needs your eye before recording: I will put the «ты» versions of scenes 2 and 3 in `docs/vo/prologue_ru_ty.md` first.

## Decision needed

Which tiers to record: A + B + D (recommended), all four, or only A.
