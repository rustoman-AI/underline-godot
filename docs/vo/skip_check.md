# Skipped-sentence check, all voice files

Whisper (large-v3-turbo) transcript of every recording against the card text, EN and RU. A take is flagged when 4 or more words in a row are missing, 6 or more words are missing in all, or more than 20% of the words are missing. Numbers written as digits and hyphenation are expected noise; every flag was read against its transcript.

**1139 recordings checked** (every row in data/vo with a file, barks and trailer takes were checked as they were made, by the same rule). **10 flagged, 4 real, all retaken.** The rest of the flags were transcription noise.

| Data file | Recordings checked |
|---|---|
| backstory.json | 300 |
| cable_radio.json | 32 |
| event_vo.json | 445 |
| fun_upgrade.json | 96 |
| narrative_intro.json | 34 |
| radio_live.json | 80 |
| radio_news.json | 40 |
| underline_vo.json | 112 |

Rows with no recording on disk (122 at the time of counting) are not part of this check; the game plays them as text.

## Flagged

| Line | Lang | Missed | Verdict |
|---|---|---|---|
| evt_rumor_south_ferry_body | RU | 2 words, 1 in a row | Not a skip. Hyphen and dash only. |
| evt_st1_counting_body | RU | 7 words, 1 in a row | Not a skip. Whisper wrote numbers as digits and misheard "Старик Кони". |
| fran_story | RU | 48 words, 0 in a row | Real. The installed recording was an old, different text, and the row was marked stale, so neither language played. Retaken in Kari (take 1), stale flag cleared; EN already matched. |
| evt_rumor_intel_tier_body | EN | 4 words, 1 in a row | Not a skip. "Site" heard as "sight", number as digit. |
| evt_st2_dir_dirty_body | RU | 6 words, 1 in a row | Not a skip. Numbers as digits, one name spelled differently. |
| fun_short_recovered | EN | 2 words, 1 in a row | Not a skip. "There is" said as "there's". |
| fun_short_power_back | RU | 2 words, 1 in a row | Not a skip. "о ней" heard as "они". |
| prologue_s1_surface | RU | 8 words, 3 in a row | Real. Dropped "когда десятки тысяч людей". Retaken (take 2), complete. |
| prologue_s3_survivors | EN | 17 words, 13 in a row | Real. Skipped the clause about the welding torch. Retaken (take 3), complete. |
| ellis_story | RU | 8 words, 7 in a row | Real. The last paragraph was cut short. Retaken in Leonid (take 1), complete. |

The four retakes were made with three takes each in the same voice; the first or best take that passed the same check replaced the file. The raw results are not committed; the tool is the local Whisper QC used for every voice batch.

Not part of this check: whether a take sounds right. That is for ears.
