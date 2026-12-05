# Flagged VO lines

Lines that failed the local check twice (first take, then one retry with adjusted settings). The game keeps the old file for these; the last new take is linked so you can judge it by ear. [flagged_reel.mp3](flagged_reel.mp3) plays them in this order with 1 s gaps; the first column is where each starts in the reel.

9 of 523 generated lines are flagged.

| Reel | Line | Lang | Role | Audio | Why (retry) | Why (first take) | Text |
|---|---|---|---|---|---|---|---|
| 0:00 | evt_rumor_jay_freight_body | RU | narrator | [last take](flagged/evt_rumor_jay_freight_body_ru.mp3) | words missed 22% | words missed 22% | Грузовая ниша Джей-стрит ещё пахнет дизелем и солью. |
| 0:04 | named_birth | RU | narrator | [last take](flagged/named_birth_ru.mp3) | words missed 43% | words missed 43% | {name} впервые подал{a} голос во дворе. |
| 0:08 | named_death_cough | RU | narrator | [last take](flagged/named_death_cough_ru.mp3) | words missed 38% | words missed 38% | {name} умер{a}, захлёбываясь кашлем. Соседняя койка пуста. |
| 0:13 | named_death_food_shortage | RU | narrator | [last take](flagged/named_death_food_shortage_ru.mp3) | words missed 27% | words missed 27% | {name} не встал{a} утром. Мискам не хватало слишком много дней. |
| 0:18 | named_seasoned | RU | narrator | [last take](flagged/named_seasoned_ru.mp3) | words missed 33% | words missed 33% | Из Бывалых ({room}). |
| 0:21 | benny_story | RU | res_m | [last take](flagged/benny_story_ru.mp3) | skipped 5 words in a row | skipped 5 words in a row | В лавке были кофе, продукты и лотерейные билеты. Колокольчик почти не умолкал.  Я продал место в грузовике на север. Купленная еда была настоящей. Оставшийся человек тоже.  Теперь называю цену до того, как покупатель решит.  Проверяй весы. Лучше спор, чем голодный человек, уверенный, что я его обманул.  Колокольчик сохранил. Хочу однажды повесить его над нормальной дверью. |
| 0:53 | vic_story | RU | res_m | [last take](flagged/vic_story_ru.mp3) | skipped 9 words in a row | skipped 9 words in a row | Отец водил меня по свалкам и объяснял, для чего служила каждая деталь.  Когда уходили, взял еду вместо его деревянного ящика. Выбор правильный. По ящику всё равно скучаю.  Подписываю находки. Нужную деталь обычно ищут в спешке.  Прежде чем брать, спросите. Найти полезный лом тоже работа.  Да, куча похожа на мусор. Насос до сборки тоже был на него похож. |
| 1:25 | fran_story | RU | res_f | [last take](flagged/fran_story_ru.mp3) | silence 1.6 s | silence 1.6 s | Бегала с поручениями по докам. Шесть языков, и ни на одном не говорили тихо.  Обещала маме не влипать в неприятности. Этому обещанию нужен хороший адвокат.  Знаю, как грузы проходят посты. Маршрут полезен, пока им могут пользоваться люди.  Продали путь караульному, предупредите тех, кто по нему ещё идёт.  Однажды спрятала лекарства в сломанном аккордеоне. Караул был благодарен, когда я перестала играть. |
| 1:59 | chris_story | RU | res_m | [last take](flagged/chris_story_ru.mp3) | skipped 7 words in a row | skipped 7 words in a row | Любил понятный утренний порядок. Знал, что нужно сделать до первых неприятностей.  Отделение разошлось после приказа, который никто не смог объяснить. Кто вернулся, не знаю.  Проверяю снаряжение. Ослабший ремень проще заметить до выхода.  Порядок должен помогать испуганным людям, а не разрешать нам издеваться над ними.  Дети прячутся от проверок. Если сапоги сухие, иногда не могу их найти. |

## Template lines (placeholders read aloud)

These event_vo rows are named-life templates: their text holds {name}, {a} or {room}, which the game fills in on screen, but a recording can only read the template. The new takes say the placeholder as a word ("name", "room"), and so did the old files. RU fails the check on it; EN passes only because Whisper hears "name" as the word name. They need a decision, not a retake: drop their audio, or rewrite them without placeholders for voice.

| Line | Lang | Check | Text |
|---|---|---|---|
| named_birth | RU | flagged | {name} впервые подал{a} голос во дворе. |
| named_death_cough | RU | flagged | {name} умер{a}, захлёбываясь кашлем. Соседняя койка пуста. |
| named_death_food_shortage | RU | flagged | {name} не встал{a} утром. Мискам не хватало слишком много дней. |
| named_seasoned | RU | flagged | Из Бывалых ({room}). |
