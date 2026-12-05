# VO pilot: automatic picks

Scored on 2026-12-05 with local tools only: whisper.cpp (large-v3-turbo) for words, ffmpeg plus a Node script for the audio measures. No listening was involved; the reel is for that.

Reels: [reel.mp3](reel.mp3) (EN and RU of each line back to back), [reel_en.mp3](reel_en.mp3), [reel_ru.mp3](reel_ru.mp3). Each winner is preceded by a short label in the narrator voice (Henry for EN, Nester for RU), 1 s gaps.

## Global rule

| Language | Rule | Lines that agree |
|---|---|---|
| EN | Narrator and radio: Natural (0.5) with light tags. Characters: Creative (0.0) with tags. | 7 of 8 |
| RU | Narrator and radio: Natural (0.5), no tags, punctuation only. Characters: Creative (0.0) with tags. | 5 of 8 |

A flat language rule fits worse: "EN Creative" agrees on 5 of 8, "RU Natural" on 5 of 8. The role rule agrees on 12 of 16 and matches the stability column in casting.md.

Why no tags for RU narration: in 3 of 4 RU narrator and radio lines the untagged take beat the lightly tagged one, by 0.07 to 0.09. In EN the tagged take won 2 of 3 radio lines.

Where RU disagrees: radio_bad (Creative won by 0.07), Maggie and Bait (both designed voices; Natural won by 0.017 and 0.007, within noise). Maggie RU and Bait RU are the weakest RU voices overall (best scores 0.87 and 0.76) and are worth a listen.

## How a take is scored

| Measure | Score 1.0 when | Weight |
|---|---|---|
| Accuracy | Whisper hears every word (1 minus 3 times WER); 0 if a tag is spoken aloud | 0.30 |
| Pitch | Pitch spread 2 to 5 semitones (flat and over-the-top both lose); whispered takes get 0.7 | 0.20 |
| Pace | EN 2.3 to 3.3 words/s, RU 1.9 to 2.9 words/s of speech time | 0.15 |
| Pauses | Pauses of 0.18 s or more equal the number of punctuation marks and [pause] tags | 0.15 |
| Loudness | Loudness spread 3 to 7 dB over speech | 0.10 |
| Defects | No clipping, no cut ending (still loud in the last 50 ms), no silence over 1.5 s; each costs 0.5 | 0.10 |

## Picks

Scores column order: accuracy · pitch · loudness · pace · pauses · defects.

| Line | Lang | Picked take | Totals (all takes) | Winner's scores | Fits rule | Why |
|---|---|---|---|---|---|---|
| 01_dawn_open | EN | [t2](01_dawn_open_t2_en.mp3) Creative, heavy pauses | t2 0.822 / t3 0.775 / t1 0.689 | 0.86 · 0.70 · 1.00 · 0.50 · 1.00 · 1.00 | no | Whisper WER 0.05, pauses match punctuation (7/7), whispered, pitch not scored. Others lost on t3: silence over 1.5 s, WER 0.04, pauses 2/4; t1: cut ending, WER 0.09, pauses 1/4. |
| 01_dawn_open | RU | [t3](01_dawn_open_t3_ru.mp3) Natural, punctuation only | t3 0.914 / t1 0.831 / t2 0.775 | 1.00 · 0.82 · 1.00 · 1.00 · 0.67 · 1.00 | yes | every word heard, pace 2.29 words/s. Others lost on t1: pauses 1/4; t2: WER 0.16, pauses 4/7. |
| 02_radio_bad | EN | [t1](02_radio_bad_t1_en.mp3) Natural, serious | t1 0.957 / t3 0.863 / t2 0.859 | 0.91 · 1.00 · 0.83 · 1.00 · 1.00 · 1.00 | yes | Whisper WER 0.03, pauses match punctuation (5/5), pace 2.72 words/s, pitch moves 4.84 st. Others lost on t3: pauses 5/3; t2: silence over 1.5 s. |
| 02_radio_bad | RU | [t3](02_radio_bad_t3_ru.mp3) Creative, one tag | t3 0.916 / t2 0.849 / t1 0.847 | 0.89 · 1.00 · 0.53 · 0.98 · 1.00 · 1.00 | no | Whisper WER 0.04, pauses match punctuation (5/5), pitch moves 4.76 st. Others lost on t2: pauses 3/7; t1: WER 0.04, pauses 3/6. |
| 03_radio_good | EN | [t1](03_radio_good_t1_en.mp3) Natural, warm | t1 0.972 / t3 0.941 / t2 0.796 | 1.00 · 1.00 · 0.72 · 1.00 · 1.00 · 1.00 | yes | every word heard, pauses match punctuation (2/2), pace 3.14 words/s, pitch moves 4.58 st. Others lost on t2: pace 3.87, pitch 6.40 st. |
| 03_radio_good | RU | [t3](03_radio_good_t3_ru.mp3) Natural, no tags | t3 0.952 / t2 0.874 / t1 0.861 | 0.86 · 1.00 · 0.93 · 1.00 · 1.00 · 1.00 | yes | Whisper WER 0.04, pauses match punctuation (3/3), pace 2.32 words/s, pitch moves 4.29 st. Others lost on t2: WER 0.08; t1: WER 0.09. |
| 04_coney | EN | [t2](04_coney_t2_en.mp3) Creative, rambling | t2 0.958 / t3 0.932 / t1 0.870 | 1.00 · 1.00 · 0.76 · 0.88 · 1.00 · 1.00 | yes | every word heard, pauses match punctuation (6/6), pitch moves 2.46 st. Others lost on t3: WER 0.04; t1: WER 0.04. |
| 04_coney | RU | [t1](04_coney_t1_ru.mp3) Creative, raspy | t1 0.940 / t3 0.927 / t2 0.877 | 1.00 · 1.00 · 1.00 · 1.00 · 0.60 · 1.00 | yes | every word heard, pace 2.41 words/s, pitch moves 3.65 st. Others lost on t2: pauses 3/7. Close call (under 0.02). |
| 05_maggie | EN | [t2](05_maggie_t2_en.mp3) Creative, sarcastic | t2 0.919 / t1 0.900 / t3 0.802 | 1.00 · 1.00 · 0.61 · 0.92 · 0.80 · 1.00 | yes | every word heard, pitch moves 4.17 st. Others lost on t1: pace 3.87; t3: pace 4.28. Close call (under 0.02). |
| 05_maggie | RU | [t1](05_maggie_t1_ru.mp3) Natural, flat | t1 0.866 / t2 0.849 / t3 0.723 | 0.81 · 1.00 · 0.60 · 1.00 · 0.75 · 1.00 | no | Whisper WER 0.06, pace 2.12 words/s, pitch moves 4.49 st. Others lost on t2: WER 0.05; t3: WER 0.13, pauses 1/4. Close call (under 0.02). |
| 06_bait | EN | [t2](06_bait_t2_en.mp3) Creative, nervous | t2 0.945 / t1 0.930 / t3 0.919 | 1.00 · 1.00 · 0.45 · 1.00 · 1.00 · 1.00 | yes | every word heard, pauses match punctuation (5/5), pace 2.94 words/s, pitch moves 2.68 st. Others lost on t3: pace 3.86. Close call (under 0.02). |
| 06_bait | RU | [t3](06_bait_t3_ru.mp3) Natural, whisper only | t3 0.762 / t2 0.755 / t1 0.664 | 0.45 · 1.00 · 0.86 · 1.00 · 0.60 · 1.00 | no | Whisper WER 0.18, pace 2.54 words/s, pitch moves 3.94 st. Others lost on t2: silence over 1.5 s, WER 0.09; t1: cut ending, pauses 3/7, pitch 9.93 st. Close call (under 0.02). |
| 07_sylvia | EN | [t2](07_sylvia_t2_en.mp3) Creative, sung opening | t2 0.911 / t1 0.887 / t3 0.828 | 0.88 · 1.00 · 0.72 · 1.00 · 0.83 · 1.00 | yes | Whisper WER 0.04, pace 2.93 words/s, pitch moves 4.37 st. Others lost on t3: pace 3.85, pitch 5.92 st. |
| 07_sylvia | RU | [t2](07_sylvia_t2_ru.mp3) Creative, sung opening | t2 0.973 / t1 0.969 / t3 0.941 | 1.00 · 1.00 · 0.73 · 1.00 · 1.00 · 1.00 | yes | every word heard, pauses match punctuation (6/6), pace 2.50 words/s, pitch moves 3.27 st. Close call (under 0.02). |
| 08_event_tense | EN | [t3](08_event_tense_t3_en.mp3) Natural, no tags | t3 0.935 / t1 0.871 / t2 0.752 | 1.00 · 0.70 · 1.00 · 0.97 · 1.00 · 1.00 | yes | every word heard, pauses match punctuation (2/2), whispered, pitch not scored. Others lost on t1: cut ending; t2: silence over 1.5 s, WER 0.03, pauses 3/6. |
| 08_event_tense | RU | [t1](08_event_tense_t1_ru.mp3) Natural, tense | t1 0.952 / t2 0.933 / t3 0.925 | 1.00 · 1.00 · 0.90 · 1.00 · 0.75 · 1.00 | yes | every word heard, pace 2.18 words/s, pitch moves 4.62 st. Others lost on t3: pauses 2/4. Close call (under 0.02). |

## Caveats

- Pitch tracking is weak on the EN narrator (Henry is breathy, under 30% voiced frames), so his pitch scores carry less weight than they seem.
- Margins under 0.02 are within measurement noise; the rule, not the single pick, is what goes into the full run.
