# Flagged VO lines

Lines that failed the local check twice (first take, then one retry with adjusted settings). The game keeps the old file for these; the last new take is linked so you can judge it by ear. [flagged_reel.mp3](flagged_reel.mp3) plays them in this order with 1 s gaps; the first column is where each starts in the reel.

3 of 527 generated lines are flagged.

| Reel | Line | Lang | Role | Audio | Why (retry) | Why (first take) | Text |
|---|---|---|---|---|---|---|---|
| 0:00 | evt_rumor_jay_freight_body | RU | narrator | [last take](flagged/evt_rumor_jay_freight_body_ru.mp3) | words missed 22% | words missed 22% | Грузовая ниша Джей-стрит ещё пахнет дизелем и солью. |
| 0:04 | benny_story | RU | res_m | [last take](flagged/benny_story_ru.mp3) | skipped 6 words in a row | skipped 6 words in a row | В лавке были кофе, продукты и лотерейные билеты. Колокольчик почти не умолкал.  Я продал место в грузовике на север. Купленная еда была настоящей. Оставшийся человек тоже.  Теперь называю цену до того, как покупатель решит.  Проверяй весы. Лучше спор, чем голодный человек, уверенный, что я его обманул.  Колокольчик сохранил. Хочу однажды повесить его над нормальной дверью. |
| 0:36 | fran_story | RU | res_f | [last take](flagged/fran_story_ru.mp3) | silence 1.6 s | silence 1.6 s | Бегала с поручениями по докам. Шесть языков, и ни на одном не говорили тихо.  Обещала маме не влипать в неприятности. Этому обещанию нужен хороший адвокат.  Знаю, как грузы проходят посты. Маршрут полезен, пока им могут пользоваться люди.  Продали путь караульному, предупредите тех, кто по нему ещё идёт.  Однажды спрятала лекарства в сломанном аккордеоне. Караул был благодарен, когда я перестала играть. |

Left as they are by decision: the Jay St rumor (Whisper writes Джей-стрит as "J-Street"; the take is fine) and Fran's story (a 1.6 s paragraph pause).

## Template lines (resolved)

The named-life rows show a template on screen ({name}, {a}, {room}). Each now has a voice-only line without placeholders (voice_en / voice_ru in data/vo/event_vo.json); the take says that line, the match with the card still uses the template, and the subtitle shows the voice-only line (Voice.spoken).

| Line | Lang | Check | On screen | Recorded |
|---|---|---|---|---|
| named_birth | RU | ok | {name} впервые подал{a} голос во дворе. | Во дворе родился ребёнок. |
| named_death_cough | RU | ok | {name} умер{a}, захлёбываясь кашлем. Соседняя койка пуста. | Кашель забрал одного из наших. Соседняя койка пуста. |
| named_death_food_shortage | RU | ok | {name} не встал{a} утром. Мискам не хватало слишком много дней. | Утром одного из наших не добудились. Миски были скудными слишком много дней. |
| named_seasoned | RU | ok | Из Бывалых ({room}). | Ещё один из наших теперь из Бывалых. |
| named_birth | EN | ok | {name} was born in the yard. | A child was born in the yard. |
| named_seasoned | EN | ok | Seasoned in the {room}. | One of ours is Seasoned now. |
| named_death_cough | EN | ok | {name} drowned in the cough. The bunk next to them is empty. | One of ours drowned in the cough. The bunk next to theirs is empty. |
| named_death_food_shortage | EN | ok | {name} did not wake. The bowls had been short for too many days. | One of ours did not wake. The bowls had been short for too many days. |
