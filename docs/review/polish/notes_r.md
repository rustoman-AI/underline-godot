# notes_r: RU run, default start (From One Room), through end of week 4 (reached start of week 5)
Settings: Russian switched in Settings from main menu BEFORE new game; From One Room; all 4 prologue scenes stepped. Time to menu ~27 s (25 s wait + Escape). 
RU switch: instant in UI (screen already RU at 0.3 s, nothing shown while loading). Log shows REQ/RES 200 ru_voice.pck then "ru_voice.pck mounted" (no visible loader/progress, no hiccup seen).
Weeks played: 1,2,3,4 (+ start of 5). Note: week counter header stays "Неделя 3" while several chained cards pop up after End turn (3 cards before Неделя 4 showed).

## Rank 1 text overflow / cut-off
[1-overflow] r_60_w5_main / r_59_w4_end_a | Week-5 card "Кто-то ведёт счёт": 4th choice ("Не сейчас") cut off below card bottom edge, no scroll hint | end turn week 4->5 
[1-overflow] r_48_night_tab / r_47_w4_after | Right-edge tab "Ночные выходы" wraps one syllable per line: "Ночны / е / выход / ы" in a narrow box (bottom right, 1230-1275, 560-645) | appears after radio room started (week 4)
[1-overflow] r_07_menu_ru | Menu disclaimer last line "Игра не связана с МТА и мэрией Нью-Йорка и не одобрена ими." touches/cut by bottom screen edge | RU main menu
[1-overflow] r_44_scrolled | Build list "Пост прослушки" description "...Один приказ в неделю." runs to the very edge of its box | build menu, scrolled
[1-overflow] r_52_observer | "Наблюдатель" dossier panel is taller than the screen: title sits over the top bar, bottom sentence "...исход уже доступного решения." touches bottom edge | bottom bar "Наблюдатель" button
[1-overflow] r_47_w4_after etc | Build-list buttons "Воздушный филь…" truncated with ellipsis in People panel (r_30_people_scroll) | People panel
[1-overflow] r_26_w3_main | Card "Синяя дуга в релейном щите": body text's last line sits right on the "Итоги решений (2)" bar, tight/touching | week 3

## Rank 2 overlapping UI
[2-overlap] r_48_night_tab | With the hint toast bar shown (week 4+) the People panel header "Люди: 10 · работают 10 · свободны 0" is half covered by the Act objective strip | People button, week 4 with hint toast
[2-overlap] r_51_network | Map ("Сеть"): "+ Совет" button top-left and the "Синод тоннеля" label sit under the objective strip / clipped at the top | week 4 Сеть
[2-overlap] r_52_observer | Observer dossier overlaps resource bar and hint bar (see rank 1)
[2-overlap] r_41_w4_main | Floating text "Во дворе ещё одна куча." drawn on top of the free compartment and persistent; also hides cell | row 3, col 1, week 4+ (first click on that cell did not open build menu: r_42)

## Rank 3 wrong language / bad forms (MAIN FOCUS)
[3-lang] r_50_wall | Стена Линии entries in English: "Неделя 3: The first paper. Вы выбрали: File it quietly in the workshop (Papers +1)." and "Неделя 2: Spare cable. Вы выбрали: Take it to the workshop." (the RU card titles are "Первая бумага" / "Бесхозный кабель") | Стена button, after week 3-4
[3-lang] r_31_journal | Raw key shown in Journal: "fun_open_w1_relay" (entry for week 3 relay card; the Подробнее detail is correct "Синяя дуга в релейном щите") | Журнал, Все tab, week 3
[3-lang] r_29_people | People panel top block "Тоннельная партия": names in English "Barnum · Бой 4", "Old Man Coney · Бой 3", "Ruth Adel", "Nora Kim", "Salty Maggie", "Bait", "Sylvia the Mermaid" while roster below has "Барнум", "Старик Кони", "Нора Ким", "Солёная Мэгги", "Наживка", "Русалка Сильвия" | People button, week 3
[3-lang] r_54_pump / r_55 | Pump dialog broken grammar: "Паводка, который надо откачать, нет." (also "8 материалов и 6 энергий" - plural of энергия; suggest "6 ед. энергии") | Откачка button, no flood
[3-lang] r_58_reserve | "4 материала даёт 10 энергий на эту неделю." plural "10 энергий" wrong (should be "10 единиц энергии"); and "Сжечь лом" vs button "Жечь" | Резерв button
[3-lang] r_35_w4_a | Spelling inconsistent: "Стиллвелла" (card "Первая бумага", also "Стиллвелл"?) vs "Стиллуэлла/Стиллуэлл" in prologue | week 3 card "Первая бумага" vs prologue scene 2
[3-lang] r_08..r_11 | Tofu/missing-glyph box next to text: "RU ▯ EN" lang toggle, "Далее ▯", "▯ Назад", "Принять смену · В машинный зал ▯" (also "Вести утра (1) ▯", "Итоги решений (2)" in card r_16/r_26/r_36 etc.) -- icon glyph not in font | prologue scenes and all cards
[3-lang] r_08_prologue1 | "над Нью Йорком" should be "Нью-Йорком" (hyphen missing) | prologue scene 1
[3-lang] r_03/r_04 | Settings RU: option labels inconsistent case: "выкл" (lowercase) vs "Редко/Часто/Ровно"; "Ровно" for Steady is odd | Settings
[3-lang] r_16_after_end1 | Chips lowercase/odd: "паводок через 10 нед.", "Поручение: Три недели не давать мнению Пенна упасть ниже −10 · 2 нед." ("мнению Пенна" unclear/odd) | week 2+
[3-register] r_10_prologue3 vs r_11 | Scene 3 narration/Inés addresses "вы" ("вы были старшим сменным инженером... ваши десять людей... Что вы приказали спасти?") while scene 4 and Mara use «ты» ("Слышишь меня, командир?!", "выбери"). The community voice may be a plural, but the card text mixes both (card Три удара: "глядя вам прямо в глаза" Jonah to the player) | prologue 3 / week 4 cards
[3-lang] r_20_w2 | Card "Бесхозный кабель": "Этот союз ремонтных бригад" (calque); Mara's card text uses third person "Мара нашла..." while speaker is Mara | week 2

## Rank 4 audio
[4-audio] general | In the RU run most cards open with no voice-length buffer: over weeks 1-4 the __au start list shows mostly 30 s music beds, 12 s ambient, 75.1 s bed, and only a handful of 8-33 s buffers (14.49, 32.73, 11.85, 28.89, 8.17) vs ~12 cards opened. So several RU cards (e.g. "Чистый воздух и ледяной бетон", "Бесхозный кабель", "Синяя дуга", "Первая бумага", "Искры на воротах Кони") seem unvoiced, or I could not tell voice from beds | cards weeks 2-4
[4-audio] r_09 | Prologue scenes: 20 s buffers play for each of the 4 scenes together with 75 s bed; no overlap of two long voices seen

## Rank 5 loads
[5-load] open->menu ~27 s (25 s wait + Escape). RU switch/ru_voice.pck mount invisible, felt instant; no loading indicator at all.

## Rank 6 console
[6-console] twice: "ERROR: Object '<Object#...>' was freed or unreferenced while a signal is being emitted from it. Try connecting to the signal using 'CONNECT_DEFERRED' ... at: ~Object (core/object/object.cpp:2324)" | during play (weeks 3-5)

## Rank 7 unclear
[7-unclear] r_24_w2_cell_mid2 / r_37 | After starting one build, all other cells and all build options go grey and the dialog says "Строится Гидропоника, готово через 1 неделю." with no explanation that only one build at a time is allowed; the same text appears on every cell (even the one where Жилые is being built) | week 2-4 building
[7-unclear] r_41_w4_main | Hint toast: "Если урожай подведёт, запасов еды хватит на 1 неделю. Построй комнату «Гидропоника»..." even though Гидропоника already exists (built week 2); also food 5, -1/week 
[7-unclear] r_28_w3_workshop_started | Objective: "Дождитесь завершения мастерской и разберитесь с найденной папкой" — no folder has been mentioned before; "вы" imperative (objective strip uses вы, hints use ты)
[7-unclear] r_26_w3 | "Следом ждёт ещё 1." under the choice (what is waiting?) 
[7-unclear] r_14_build_filter | "Жильё 8" in build list is an icon+number with no unit/label; "+0 / нед." for the generator/workshop gives no hint what the room does
[7-unclear] r_35/r_38 | Cards Находка/Первая бумага/Искры/Три удара have no speaker portrait or a mismatching one (Находка shows Джона but text third person)
[7-unclear] r_16_after_end1 | Cards from end turn: header stays "Неделя 3" while week-3 chain cards pop; week advances only after 3-4 cards, confusing

## Rank 8 unfinished
[8-unfinished] r_02_menu / r_07 | Web menu has "Выход" (Quit) button and "Intro"/"Вступление" ; (known)
[8-unfinished] r_52_observer | "Шнур слова" looks like a button/field, "Ничего не надето" repeated 7 times; looks unfinished

## ART
(none obvious.) r_01/r_12: blue "free compartment" art identical in all cells (repetitive); r_41_w4_main row 3 col 1 pile art covered by text.

## Screenshots: r_01 .. r_60 in this folder.
