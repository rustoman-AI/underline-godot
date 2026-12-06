# Literal translation audit EN/RU, 2026-10-17

Read-only audit to prepare the wording pass. Nothing in the game was changed.

Rule going forward: each language is written natively. Same meaning, different words. A rewrite below is a suggestion in the language that reads badly; the lead decides.

Sources read: `data/ru.json` (all 1243 keys), `data/howto.json`, `data/hints.json`, `data/leader_lines.json`, `data/truth.json`, `data/events.json` (via ru.json), `data/events_pool.json`, `data/events_story.json`, `data/events_leaders.json`, `data/station_communities.json` + `_en.json`, Russian literals in `sim/game.gd`, `sim/copy.gd`, `ui/station.gd`. Not read line by line: `backstories.json`, `resident_profiles.json`, `endings.json`, `characters_coney.json`, the `events_checks.json` ru maps (their main lines are in ru.json and were read there).

Project rule kept in the rewrites: no dashes in player text (the l10n runtime pass flags them), so the rewrites restructure instead of using «это — то».

## Summary of patterns

1. **«Двор» for "yard".** The English calls the station "the yard" (a rail yard). In Russian «двор» is a courtyard, and «на дворе» means "outdoors, in the weather". It shows on the stock tooltip («Двор даёт %d и тратит %d»), lock reasons («на дворе %s»), events and the win line. Use «станция» (or «депо», if the yard image matters).
2. **One Russian word, two game meanings.**
   - «жетоны» is the currency (Tokens) *and* the dead men's tags in events («Жетоны оставили», «Жетон вернулся»). A Russian player reads "a token came back".
   - «уровень» is both the floor of the station (Level 1, lower level) *and* the upgrade tier («%s, уровень %s»). Leader lines already say «ступень» for an upgrade; use it everywhere.
   - «линия» is the metro line *and* a party line («проповедует линию Синода») *and* the rumour network («Фрэн говорит по линии»).
   - «лента» is used for a drive belt. In Russian a belt in a machine is «ремень»; «лента» is tape or a conveyor.
   - «считает» = counts *or* thinks. «Кто-то считает» (the central mystery line, in truth.json and three story events) reads first as "someone thinks / has an opinion". «Металл не считает» reads as "metal does not think". Use «ведёт счёт» / «отсчитывает».
   - «Холод» is the season (the cold) *and* the opinion band "Cold". On the leader sheet «Отношение: Холод» reads as weather.
   - «Барахольщик» is the trait "Black marketeer" *and* «Барахольщики», the Canal St community. Different things, same word.
   - «Милиция» (Aqueduct sheet) is Russian for police, not a militia.
3. **"Ты" and "вы" mixed.** The how-to card, hints, Network lock reason («Набери их») and most new events say «ты»; the rest of the UI, old events and Directorate/Synod leaders say «вы». Some events switch inside one card (`lc_exchange_accepted`: «для вашей станции» after «ты» elsewhere in the file). Pick one for the narrator and UI. Suggestion: UI and narrator «ты» (it is a personal, close game, and the how-to already speaks so), leaders keep their own voice (Abelard and Dorothy «вы», Bernie, Marcel, Niki «ты»).
4. **English idioms carried over word for word.** "people against beds" → «люди против коек»; "hold the line" → «держать черту»; "the roll stands" → «бросок остаётся»; "take off the books" → «снять с правил»; "the price is not kind" → «цена не добрая»; "the room is listening" → «комната слушает»; "keep alive" → «сохранить живыми»; "stays dark" (a button) → «остаётся тёмным»; "come to your door" → «приходят к твоей двери»; "in order" → «по порядку».
5. **English word order and genitive chains in Russian.** «Это склад Депо, забытый»; «Ворота, снова»; «Фильтровщики самых больших лёгких юга»; «Лагерь пересадки проводников Ники Ортеги по тёмным путям»; «двери которой заржавели открытыми»; «Разделить короткую еду на всю комнату».
6. **Meaning lost in Russian.** «Бенни машет дрезине» (he waves *at* it; EN: he waves it in); «Еды на эту неделю больше, чем в запасе» (says there is *more* food than stored; EN: meals outrun the stores); «Койки, которые вы освободили, удержали Рут»; «то, что не их дело отдавать» (EN: not theirs to give).
7. **Grammar and gender slips** (bugs, not style). «Обрывок, который хранила Берни» (Bernie is a man); «Колесу холодно и ей нужна пластинка» (Колесо is neuter); `LOST %s умер` for women too; «Инез Колдер» in events_pool vs «Инес Кальдер» in ru.json.
8. **English that reads as translated from Russian** (station sheets were written in Russian first; some leader lines too): "Head of Lamps" (from «Старший по фонарям»), "For you, no entry" (from «без записи»), "Cramped, rats, but rich", "Someone's answers on the air", "Documents: the burst was predicted months ahead", "Antagonists: you cannot talk them round".
9. **Same thing, different Russian names.** «тоннель» and «туннель» both used; «клетка» (UI) vs «ячейка» (hints, events) for a grid cell; «митинг» vs «сход»; «Рассветный отчёт» (UI) vs «утренний отчёт» (how-to); «Расчётный совет» vs «Совет Курса» (one sheet); «Саут-Ферри» vs «Южный паром»; «Симпатия» vs «сочувствие»; «посланник» (UI) vs «послы» (how-to); «рабочий» (copy.gd plural) vs «работник» (ru.json).

## Top 40: the most visible strings

Order: how-to card and hints (every new player), top bar and room sheet, first-week events, station orders, then the first leader meeting.

| # | Where | EN now | RU now | What is wrong | Rewrite |
|---|---|---|---|---|---|
| 1 | howto.json lines[4] | The people count at the top, like 25/20, is people against beds: past the beds, discontent climbs. | Счётчик людей наверху, например 25/20, это люди против коек: сверх коек растёт недовольство. | «против» means opposition; calque of "X against Y". The EN is also unclear. | RU: «Число наверху, например 25/20, значит 25 человек на 20 коек. Кому не хватило койки, тот злится.» EN: "The count at the top, like 25/20, means 25 people for 20 beds. Anyone without a bed adds to discontent." |
| 2 | howto.json lines[0] | Your goal: keep your people alive for forty weeks, and find out why the surface went silent. | Твоя цель: сохранить людей живыми сорок недель и выяснить, почему замолчала поверхность. | «сохранить живыми» is a calque of "keep alive". | RU: «Твоя задача: продержаться сорок недель, сберечь людей и узнать, почему замолчала поверхность.» |
| 3 | howto.json lines[1] | Each week: read the dawn report, decide, ... | Каждая неделя: прочти утренний отчёт, ... | Nominative «Каждая неделя:» copies "Each week:". Also «утренний отчёт» vs UI «Рассветный отчёт». | RU: «Каждую неделю: прочти утренний отчёт, прими решения, расставь людей по комнатам, копай и строй, потом нажми «Конец хода».» (and rename the UI title to match, see #12) |
| 4 | howto.json lines[2]; hints.json end_turn | ... End turn stays dark until you make it. | ... «Конец хода» остаётся тёмным, пока ты не выберешь. | A button "staying dark" is an English image; in Russian a button is inactive or does not press. «Карточка на рассвете это либо...» also wants a dash. | RU: «Утром открывается карточка: новая неделя или событие. Пока событие ждёт ответа, «Конец хода» не нажимается.» |
| 5 | howto.json lines[3] | Tap a room, then a name. | Нажми комнату, затем имя. | «нажать» needs «на»; reads like a word list. | RU: «Нажми на комнату, потом на имя.» |
| 6 | howto.json lines[5] | Leaders come to your door. Each has a price. | Лидеры приходят к твоей двери. У каждого своя цена. | Calque "come to your door". | RU: «К тебе будут приходить главы фракций. У каждого своя цена.» |
| 7 | howto.json lines[6] | ... trade, envoys, squads, bunkers ... The Journal, then Truth, shows what you have learned about the Silence. | ... торговля, послы, отряды, бункеры ... Журнал, затем «Правда», показывает, что ты узнал о Тишине. | «послы» vs UI «Посланник»; "Journal, then Truth, shows" is English syntax. | RU: «... торговля, посланники, отряды, бункеры. ... Что ты узнал о Тишине, смотри в журнале, вкладка «Правда».» |
| 8 | howto.json title | How to hold a station | Как держать станцию | «держать» = hold in the hand / keep (a shop). | RU: «Как удержать станцию» |
| 9 | hints.json network | Open the Network to meet the powers around you. | Открой «Сеть», чтобы встретить силы вокруг тебя. | «встретить силы» is a calque of "meet the powers". | RU: «Открой «Сеть»: там видно, кто хозяйничает на соседних станциях.» |
| 10 | hints.json dig | Tap a dark cell to dig a new space. | Нажми на тёмную ячейку, чтобы выкопать новое место. | «ячейка» here, «клетка» in all UI; «новое место» is vague. | RU: «Нажми на тёмную клетку, чтобы её выкопать.» |
| 11 | ru.json `%s %d on hand. The yard makes %d and uses %d. By dawn: %d.` (stock tooltip, top bar) | The yard makes ... | Двор даёт %d и тратит %d. | «Двор» = courtyard (pattern 1). Same in `Needs %s, the yard has %s.` → «на дворе %s» (= "outdoors"). | RU: «%s: сейчас %d. Станция даёт %d и тратит %d. К утру будет %d.» / «Нужно %s, на станции %s.» |
| 12 | ru.json `Dawn report` | Dawn report | Рассветный отчёт | Calque; not how a Russian report is named; conflicts with how-to. | RU: «Утренняя сводка» |
| 13 | ru.json `Power order` | Power order | Очередь энергии | Means "the queue of energy". It is the priority list for who keeps power. | RU: «Кому энергию первым» or «Порядок отключения» |
| 14 | ru.json `Higher rooms keep their power when it runs short. The rest go dark.` | | Верхние комнаты держат энергию, когда её не хватает. | «держат энергию» = they hold/store it. | RU: «Когда энергии мало, её первыми получают комнаты выше в списке. Остальные гаснут.» |
| 15 | ru.json `%s, tier %s`, `Tier %s`, `Tier %s: %s` | tier | уровень | Collides with station Level («Уровень %d, клетка %d», «нижний уровень»). | RU: «ступень» («%s, ступень %s»). Leader lines already say «ступень». |
| 16 | ru.json `Room output ×%s.` | output | Выход комнат | «Выход» = exit. | RU: «Выработка комнат ×%s.» |
| 17 | ru.json `Everyone eats every week. Running short costs hope, ...` (food and air tooltips) | Running short costs hope | Нехватка стоит надежды | Calque "costs hope". | RU: «Все едят каждую неделю. Если еды не хватает, падает надежда, а люди могут умереть.» |
| 18 | ru.json `Level %d, cell %d. An open floor.` / `Build Quarters on a dug floor.` | open floor | Открытый пол | "Open floor" is a calque; in Russian a floor is not "open". | RU: «Уровень %d, клетка %d. Место расчищено.» / «Постройте жилые на расчищенной клетке.» |
| 19 | ru.json `Red check. One roll. It stands.`; game.gd:5733 `The roll stands.` | It stands. | Он остаётся. / Бросок остаётся. | Calque of "the result stands". | RU: «Красная проверка. Один бросок, переиграть нельзя.» / «Перебросить нельзя.» |
| 20 | ru.json `The hall pulls the platform back from a revolt.` (rally) | | Зал оттягивает платформу от бунта. | Word for word; «оттягивать платформу» is physical. | RU: «Митинг остужает платформу, бунт откладывается. Недовольство %+d. Надежда %+d.» |
| 21 | ru.json `Take %s off the books.` (repeal button) | | Снять «%s» с правил. | "Off the books" idiom copied. | RU: «Отменить закон «%s».» |
| 22 | ru.json `Forty weeks. The yard is still yours.` (win line) | | Сорок недель. Двор всё ещё ваш. | «Двор» (pattern 1). | RU: «Сорок недель позади. Станция всё ещё твоя.» |
| 23 | ru.json `The platform turned.` (loss line) | | Платформа повернулась против вас. | Platforms do not turn in Russian. | RU: «Платформа взбунтовалась.» |
| 24 | ru.json `Charcoal beds clog` event text | Mara says the air filters are pulling dust. Someone has to open the stacks. | Мара говорит, фильтры тянут пыль. Кто-то должен открыть слои. | "stacks" → «слои» is meaningless; «тянут пыль» copies "pulling dust". Week 1 event. | RU: «Мара говорит, фильтры гонят пыль в проходы. Надо вскрыть угольные кассеты и вычистить.» Title: «Угольные кассеты забились». |
| 25 | ru.json `A sermon in the passage` | Ellis is preaching the Synod's line ... | Эллис проповедует линию Синода у фильтров. | «линия» = metro line here (pattern 2). | RU: «Эллис проповедует у фильтров по-синодски. Несколько ваших слушают.» |
| 26 | ru.json `Traders with sacks` (week 2) | Benny waves in a handcar from the Exchange side. ... The price is not kind. | Бенни машет дрезине со стороны Биржи. ... Цена не добрая. | Meaning lost: he waves *at* the handcar. «Цена не добрая» is a calque. | RU: «Со стороны Биржи подкатывает дрезина, Бенни машет: сюда. Мешки с едой настоящие. Цена кусается.» |
| 27 | ru.json `Owen counts the bowls` choices | Split the short meal across the room / Hold the line and promise tomorrow | Разделить короткую еду на всю комнату / Держать черту и обещать завтра | Both are word for word. | RU: «Поделить что есть на всех» / «Стоять на своём и обещать, что завтра хватит» |
| 28 | ru.json `Two bunks are empty` | They left their tags. | Жетоны оставили. | «Жетоны» is the currency (pattern 2). Same in `A tag comes back` «Жетон вернулся», «Во дворе жетон с пустых коек». | RU: «Номерки оставили.» / «Номерок вернулся» / «На станции нашли номерок с пустой койки.» |
| 29 | ru.json `A wet cough` | Tell them to work through it | Велеть работать так | «так» means nothing here. Follow-up `Ruth worked through it, like you asked.` «Рут работала так, как вы велели» loses the point. | RU: «Велеть работать через силу» / «Рут, как вы велели, работала через силу. Кашляют ещё двое.» |
| 30 | ru.json `Hal will not sleep` | Give him a bench and a watch | Дать ему скамью и дозор | Calque. | RU: «Поставить его в ночной дозор» |
| 31 | ru.json `Ada wants a curtain` | It is a small thing, and the room is listening. | Мелочь, и комната слушает. | "The room is listening" idiom. | RU: «Мелочь, но все ждут, что вы ответите.» |
| 32 | ru.json `The pantry comes up short` | This week's meals outrun the stores. | Еды на эту неделю больше, чем в запасе. | Says the opposite: "there is more food than in stock". | RU: «На этой неделе съедят больше, чем лежит в кладовой. Материалы закроют разрыв. Если не тратить, уйдёт то, что вы копили.» |
| 33 | ru.json `The grow lamps snap` / `A belt on the hydroponic lamps snaps` / `Spend %s to seat the belt` | belt | лента; «Лампы роста»; «посадить ленту» | Drive belt is «ремень»; «лампы роста» is a calque (= фитолампы); «посадить ленту» copies "seat the belt". | RU: «Лопнул ремень на фитолампах» / «Потратить %s и натянуть ремень» |
| 34 | ru.json `Send envoy` (station order) | Send envoy | Послать посланника | Tautology. | RU: «Отправить посланника» |
| 35 | ru.json `Spread our name` (station order) | Spread our name | Нести наше имя | Biblical calque. | RU: «Славить нас» or «Пустить молву о нас» |
| 36 | ru.json `%s will buy sympathy at %s` (intent) | buy sympathy | будет покупать сочувствие | Sympathy as a stat is «Симпатия» elsewhere; «покупать сочувствие» = buy condolences. | RU: «%s скупает симпатии на станции %s» |
| 37 | ru.json `Needs %d soldiers. Recruit them at your station.` (march lock) | | Нужно бойцов: %d. Набери их на своей станции. | «ты» in a UI that says «вы» on the next line (pattern 3). | Whichever address is chosen; e.g. «Нужно бойцов: %d. Набрать их можно на своей станции.» |
| 38 | ru.json `Cold` (opinion band) | Cold | Холод | Noun = the cold season (pattern 2). | RU: «Прохладно» (and `Hostile` «Враждебно», `Useful` «Полезно», `Wary` «Настороже», `Pact` «Союз») |
| 39 | leader_lines depot.bands.useful (first leader meeting) | Your people hold their joints. I remember that. | Твои люди держат стыки. | EN reads translated: "hold their joints" is not English. | EN: "Your crews keep their rail joints tight. I notice that. Sit. I'll pour tea." |
| 40 | ru.json `Black marketeer` (trait) | Black marketeer | Барахольщик | Wrong meaning (hoarder, junk lover) and clashes with the Canal St community «Барахольщики». | RU: «Спекулянт» |

## By area

### UI buttons, top bar, sheets (ru.json)

| Key | EN now | RU now | What is wrong | Rewrite |
|---|---|---|---|---|
| `Drag a name onto a room, or tap a room and pick.` and all `Нажмите ...` | | Перетащите / Нажмите | «вы» while how-to says «ты» (pattern 3) | Pick one address |
| `no trait` | no trait | без черты | «черта» alone = a line | RU: «без особенностей» |
| `Insomniac` | Insomniac | Бессонница | Names the illness; other traits name a person (Ветеран, Клаустрофоб) | RU: «Полуночник» or «Страдает бессонницей» |
| `Keepsake` | Keepsake | Вещь | Too bare | RU: «Памятная вещь» |
| `Look`, `Hook` (dossier tabs) | Look / Hook | Облик / Зацепка | «Зацепка» and "Hook" are writer jargon in both | EN: "Appearance" / "What drives them"; RU: «Внешность» / «Что ими движет» |
| `Dig in progress`, `Digs finish %s sooner.` | | Копка идёт / Копка короче на %s | «копка» is a garden word | RU: «Идёт проходка» / «Проходка быстрее на %s» |
| `The week closes. The tunnels will remember this.` | | Неделя закрывается. Туннели это запомнят. | «закрывается» = like a shop; «туннели» vs «тоннели» elsewhere | RU: «Неделя подходит к концу. Тоннели это запомнят.» |
| `The week broke.` | The week broke. | Неделя сломалась. | Opaque in both | EN: "Something broke this week." RU: «Неделя не задалась.» Check what state it reports. |
| `%s is at %d, and this room is part of what makes it.` | | %s: %d. Эта комната это производит. | Double «это», wrong claim (the room is one of the sources) | RU: «%s: %d. Эта комната тоже даёт свою часть.» |
| `Hold a rally?` vs `%s: a hall for laws and rallies.` | rally | митинг / сход | Two words for one action | Pick «сход» or «митинг» |
| `Used by: a staffed hall, rallies, and some laws` | | Уходит на: зал со сменой ... | «зал со сменой» is odd | RU: «Уходит на: работу зала, сходы и некоторые законы» |
| `In plain words: he takes %s.` | | Прямо: он забирает %s. | «Прямо:» = straight ahead | RU: «Если по-простому: он забирает %s.» |
| `Uncertain.` | Uncertain. | Наугад. | «Наугад» = at random (an action), not a forecast | RU: «Как повезёт.» |
| `Base %s` | base %s | база %s | «база» = military base | RU: «основа %s» or «без бонусов %s» |
| `Memory %d` (0 to 100 stat) | Memory %d | Память %d | Reads as computer memory | RU: «Воспоминания %d» |
| `Underline is a work of fiction...` | | Игра Underline является художественным вымыслом. | «является» is office Russian, copies "is" | RU: «Underline выдумана от начала до конца. Люди, общины и события придуманы...» |
| `Cathedral Pkwy` | | Кафедральный парк | Parkway is not a park | RU: «Катидрал-Паркуэй» (old l10n audit already lists station names) |
| `The road to South Ferry` | | Дорога к Южному парому | «Саут-Ферри» everywhere else | RU: «Дорога на Саут-Ферри» |
| `Speaker of the Rate` vs station sheet | | Председатель Расчётного совета / Совет Курса | Same council, two names | Pick «Расчётный совет» |
| `They strike back for %s.` | | Они будут мстить %s. | Dative reads "take revenge on %s"; should be «за» | Check what %s is; likely «Они отомстят за %s.» |
| `LOST %s died.` and game.gd:4330, 4332 | | LOST %s умер. | Masculine for every resident; also the `LOST`, `SICK`, `BACK`, `ПРОВЕРКА`, `СТАВКА` tags are not in `Copy.gloss` tag list (copy.gd:152) | Gendered form or «%s больше нет.»; check how these tags are shown in RU |
| `AGENT a rival rumor moves through the yard` (game.gd:2079) | | По двору прошёл слух соперника. | «двор» + calque | RU: «По станции ползёт слух, пущенный соперником.» |
| `Station ambience and the menu tone are not included yet.` | | | Contradicts the ElevenLabs credit line that says they are | Not wording; flag for the lead |

### Events (week 1 to 6 first)

| File, id | EN now | RU now | What is wrong | Rewrite |
|---|---|---|---|---|
| events.json quarrel | Jonah and Owen are shouting about who ate the extra rations. | Джона и Оуэн орут, кто съел лишний паёк. | Missing «о том» | RU: «Джона и Оуэн на всю платформу спорят, кто съел лишний паёк.» |
| events.json clog choice | Run it dirty | Гнать грязным | Clipped calque | RU: «Пусть работает грязным» |
| events.json rumble choice | Shore it up | Закрепить крепью | Tautology | RU: «Поставить крепь» |
| events.json cable | It is Depot stock, forgotten. | Это склад Депо, забытый. | English word order | RU: «Забытый запас Депо.» |
| events.json vic | Leave it in his name | Оставить на его имя | Bank calque | RU: «Оставить Вику» |
| lamps_next | The lost crop is still the story at meals. The next belt looks thin. | Потерянный урожай всё ещё история за едой. Следующая лента выглядит тонкой. | Two calques | RU: «За едой всё ещё вспоминают пропавший урожай. Новый ремень тоже на ладан дышит.» |
| lamps_next choice | Thank the crew in front of the room | Поблагодарить бригаду при комнате | «при комнате» | RU: «Поблагодарить бригаду при всех» |
| refugees_next | The gate, again | Ворота, снова | English word order | RU: «Снова у ворот» |
| refugees_next | A child is asking for them by name. | Ребёнок спрашивает их по имени. | Means "addresses them by name" | RU: «Ребёнок зовёт их по именам.» |
| quarrel_next | Sending them back to work did not end it. | Работа это не кончила. | Calque | RU: «Работой это не закончилось.» |
| smuggler_next | End it | Кончить это | Calque | RU: «Завязать с этим» |
| smuggler_next | Fran tells the line you sent her crate back. | Фрэн говорит по линии ... | «по линии» = along the metro line | RU: «Фрэн разнесла по всей ветке, что вы вернули ящик.» |
| cough_next | The beds you cleared held Ruth. The cough is in the next bunk now. | Койки, которые вы освободили, удержали Рут. | Meaning garbled | RU: «Рут уложили на освобождённую койку. Теперь кашляют на соседней.» |
| events_pool birth | People bring things that are not theirs to give | Люди несут то, что не их дело отдавать | Wrong meaning ("not their business") | RU: «Люди несут последнее, что у них есть, даже чужое: кружку, шарф, обмылок.» |
| events_pool inez_count | Inez Calder | Инез Колдер | ru.json says «Инес Кальдер» | Use «Инес Кальдер» |
| events_pool bait_throw | He does not say what he is afraid it is. | Чего он боится, что это такое, он не говорит. | Tangled | RU: «Что он боится там увидеть, он не говорит.» |
| events_pool coney_errand | takes the plush tiger head off his hair ... the Wheel is cold and wants a record | снимает с головы плюшевую голову тигра ... Колесу холодно и ей нужна пластинка | «голову» twice; «ей» for neuter Колесо | RU: «Старик Кони стаскивает с макушки плюшевую тигриную голову ... Колесу холодно, ему нужна пластинка» |
| events_story st1_counting | Someone is counting / metal does not count | Кто-то считает / металл не считает | Counts or thinks (pattern 2) | RU: «Кто-то ведёт счёт» / «металл считать не умеет» |
| events_story st1_floor_rumor | People inside shout minutes at each other | перекрикиваются протоколами | Both odd; RU calque | RU: «Люди внутри круглые сутки зачитывают друг другу протоколы, перекрикивая друг друга.» |
| events_story st1_dosimeter | Someone left them here in a hurry, or in order. | в спешке или по порядку | «по порядку» = one after another | RU: «Их бросили здесь в спешке. Или повесили так нарочно.» |
| events_story st1_substation | with its doors rusted open ... the sort of place where scouts disappear | двери которой заржавели открытыми ... Это ещё и такое место, где разведчики пропадают. | Two calques | RU: «Двери проржавели и не закрываются. ... Только в таких местах разведчики и пропадают.» |
| events_story st2_depot_honest | The scrap Bernie kept | Обрывок, который хранила Берни | Bernie is a man | RU: «Обрывок, который сберёг Берни» |
| events_story st3_floor | Helena Brook reads the quorum. | зачитывает кворум | A quorum is checked, not read | RU: «Хелена Брук проверяет кворум.» |
| events_story st3_decision | the rest stays buried | остальное остаётся погребённым | «погребённый» = buried in a grave | RU: «а остальное пусть лежит под спудом» |
| events_story st3_observatory | He has counted since the first day. | Он считает с первого дня. | Counts or thinks | RU: «Он ведёт счёт с первого дня.» |
| events_leaders lc_directorate_accepted | whether the Directorate keeps names the way it keeps trains | ведёт ли Дирекция имена так же, как ведёт поезда | Calque on "keeps" | RU: «не учитывает ли Дирекция людей так же, как вагоны» |
| events_leaders lc_exchange_accepted | The numbers are uncomfortably well informed. | Цифры неприятно хорошо осведомлены. | Calque; also «вашей» after «ты» in the same file | RU: «Цены подозрительно точные. Они знают, что вы едите.» |
| events_leaders lc_exchange_refused | A loaf, two months old | Буханка двухмесячной давности | Reads as a stale loaf in both; it is a two-month-old debt | EN: "A two-month-old tab for a loaf"; RU: «Долг за буханку, двухмесячный» |
| events_leaders lc_synod_refused | Match the soup | Ответить своим супом | Calque | RU: «Сварить суп не хуже» |

### Leaders (leader_lines.json)

Mostly written well; the few problems:

| Key | EN now | RU now | What is wrong | Rewrite |
|---|---|---|---|---|
| black_flag.title | Head of Lamps | Старший по фонарям | EN is a calque of the Russian | EN: "Lampmaster" or "Keeper of the Lamps" |
| exchange.bands.pact | For you, no entry. People have been killed over that compliment. | Для тебя без записи. | EN "no entry" means "you may not enter"; translated from «без записи» | EN: "For you, I don't write it down. People have died for that kind of compliment." |
| exchange.trade | Let me write it on my arm. You'll remember better. | Дай запишу на руке. Ты запомнишь лучше. | Logic breaks in both: he writes, you remember | EN: "I'll write it on my arm, so you'll remember who to pay." RU: «Запишу на руке, чтобы ты не забыл, кому должен.» |
| black_flag.accepted | Done. ... It's only people walking. | Идёт. ... Это просто идут люди. | «Идёт» (deal) then «идут люди» in the next breath reads as a pun | RU: «Договорились. ... Это просто люди идут.» |
| directorate.bands.wary | You are listed as pending. | Вы числитесь как «ожидает». | Form language copied | RU: «Вы у нас пока в графе «на рассмотрении».» |
| depot.bands.useful | Your people hold their joints. | Твои люди держат стыки. | EN reads translated (see Top 40 #39) | see #39 |

### Station sheets (station_communities*.json; RU written first, EN translated)

| Station | Field | EN now | RU now | What is wrong | Rewrite |
|---|---|---|---|---|---|
| eastwater (Bowling Green) | who | Filter keepers with the biggest lungs in the south. | Фильтровщики самых больших лёгких юга. | Genitive chain, reads "filter keepers of the biggest lungs" | RU: «Хозяева самых мощных фильтров на юге. Продают воздух по талонам.» |
| westfield (Aqueduct) | who | A militia on the edge of the network ... | Милиция окраины, не пускает чужих. | «Милиция» = police | RU: «Ополчение с окраины сети, чужих не пускает.» |
| westfield | conflict | Antagonists: you cannot talk them round ... | Антагонисты: ... | Design-doc word in player text, both | EN: "There is no talking to them. Hold them off or break them." RU: «Договориться с ними нельзя. Только сдержать или разбить.» |
| brickworks (Atlantic Av) | who | A transfer camp of Niki Ortega's guides along the dark tracks. | Лагерь пересадки проводников Ники Ортеги по тёмным путям. | Four genitives in a row | RU: «Кочевой лагерь проводников Ники Ортеги. Водят людей тёмными путями, плату берут едой.» |
| dockyard (Chambers St) | conflict | You decide whom to back. | Игрок решает, кого держать. | «Игрок» breaks the fourth wall; «держать» ≠ back | RU: «Кого поддержать, решать тебе.» |
| riverside (Botanic Garden) | who | Their aim: one of their own as Mayor of the Metro. | Цель: своя сестра в Мэрах метро. | «в Мэрах» is broken | RU: «Хотят, чтобы Мэром метро стала одна из сестёр.» |
| trampark (Wall St) | conflict | the Rate Council | Совета Курса | Same sheet says «Расчётного совета» | Use one name |
| library (Jay St) | art | boards covered in formulas | доски с формулами-символами | «формулы-символы» is padding | RU: «доски, исписанные формулами» |
| archive (City Hall) | conflict | Documents: the burst was predicted months ahead. | Документы: всплеск предсказали за месяцы. | Notes, not sentences, both | EN: "They have papers showing the burst was predicted months ahead." RU: «У них есть бумаги: всплеск предсказали за несколько месяцев.» |
| archive, vault, oldcommand | community | The Floor bunker | бункер «Этаж» | Lowercase start, unlike every other community | RU: «Бункер «Этаж»» |
| vault (South Ferry) | art | An old loop with a view of the harbour | Старая петля | «петля» = noose | RU: «Старое разворотное кольцо с видом на гавань и Статую Свободы.» |
| clocktower (Canal St) | who | Cramped, rats, but rich. | Тесно, крысы, но богаты. | EN reads translated from Russian | EN: "Cramped and full of rats, but rich." |
| signal (Myrtle-Willoughby) | conflict | Cables to the surface and someone's answers on the air. | Кабели до поверхности и чьи-то ответы в эфире. | EN is a word-for-word copy of the Russian | EN: "Cables run to the surface, and someone answers on the air." |
| vault | conflict | Weapons and the lists of those let inside. | Оружие и списки тех, кого пустили внутрь. | Note style, both | EN: "They hold the weapons, and the list of who got in." RU: «У них оружие и список тех, кого пустили внутрь.» |

### Truth page (truth.json)

| Id | EN now | RU now | What is wrong | Rewrite |
|---|---|---|---|---|
| depot_order | lock the gates ... walked the trains out by lantern | запереть створки ... вывела поезда по сигнальному фонарю | «створки» = window or shell valves; «по фонарю» is not how lamps guide | RU: «закрыть решётки ... вывела составы при свете фонарей» (also st2_depot_honest, st2_depot_dirty) |
| directorate_ledger | The reserve ledger | Резервный журнал | «журнал» clashes with the game Journal | RU: «Резервная ведомость» (also «журнал» in st2_dir_*) |
| synod_recording | Someone is counting. | Кто-то считает. | Counts or thinks | RU: «Кто-то ведёт счёт.» |

### How-to and hints

All in Top 40 (#1 to #10). Note also that the how-to and hints use «ты», the rest of the UI «вы».

## Suggested order for the pass

1. Decided 17 Oct by the owner: «ты» for UI, narrator, hints and events; leaders keep their own voice (Abelard and Dorothy «вы», Bernie, Marcel, Niki «ты»). See docs/DECISIONS.md.
2. Replace «двор», belt «лента», tag «жетон», tier «уровень», «считает» (pattern 1 and 2) everywhere; these are search-and-rewrite jobs with a known word list.
3. Fix the bugs in pattern 7 (gender, name spelling). They are wrong in any style.
4. Rewrite the Top 40.
5. Then events, station sheets, leaders by area.
