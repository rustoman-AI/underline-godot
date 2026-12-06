# Narrative and campaign onboarding audit

November 16, 2026. Scope: both languages, narrative data, event scheduling, audiences,
radio, personal stories, marks, evidence, endings, and the first campaign hour.

## Delivery status

**Applied:** the interactive premise, faction orientation, narrative prerequisites,
guaranteed first document and Act I call, progressive classic-run tool visibility,
act goal, prose rewrites, consistent evidence/endings, and stale recording safeguards.

**Specified below, not implemented:** `from_one`, the ten-survivor reconstruction
campaign. The playable start still uses classic's six rooms. No one-room start is
being claimed by this pass. This distinction matters: deleting five rooms without
replacing their beds, storage and production would make an unwinnable tutorial.

`data/narrative_campaign.json` records that implementation status explicitly.
Existing unflagged saves retain their scheduling. A new player run enables
`narrative_v1`; pure simulations remain classic by default. Save schema stays 28.

## What was broken and what changed

| Finding | Cause | Applied correction |
| --- | --- | --- |
| Begin opened on a relay failure | No premise before `fun_open_w1_relay`; a general controls tutorial could precede the story | `narrative_silence`, then `narrative_neighbors`, precede ordinary cards. They count as large dawn cards without changing classic pool RNG. General how-to no longer interrupts this opening. |
| Bernie demanded papers before papers existed | His arrival reads radio/week conditions; `st1_first_paper` was an optional, competing W3–14 story draw | Guarantee the document in W3. Depot audiences require its **resolved choice**, not merely `events_seen`. Earliest ensuing dawn is W4. |
| First document did not clearly introduce the Stillwell copy | It described only reserve procurement, while Bernie referred to a gate order | The recovered folder explicitly contains the gate order and advance supply memo. |
| Burning the first document could create a second imaginary copy | Later pitch, toast and journal assumed a physical copy was burned for Bernie | Pitch and deal name concern suppression. Receipts distinguish destruction of an actual Papers clue from agreement without a clue removed. Later memory/apprentice scenes work with either chronology. |
| Later consequences referred to scenes never encountered | `lc2_*` only checked leader answer and elapsed time | Every second consequence requires its corresponding first consequence to resolve. The Synod listener testimony also requires her first listener scene. |
| Favors and ideological demands used unexplained names | Factions were presented as attitudes, ledgers and symbols | A common orientation explains all five powers and the Sisters; actual audience openings identify each leader's work and leverage. Story favors require a previous answered audience. |
| Follow cards could be injected without their parent | `chain_only` kept them out of random draws, but was not itself a completion prerequisite | Every authored `follow` edge has a completed-parent rule. Central presentation, pool and needs gates enforce it; delayed follows wait instead of being silently discarded. |
| A dead or absent speaker could return to deliver an incident | Events named residents without checking their presence | Referenced resident IDs are checked against living, present residents in narrative runs. These are identity checks, not assumptions based on a name still existing in an archive. |
| Birth and burial prose invented history | Random incidents could announce a first baby or three recent deaths without those facts | Naming requires a real recent birth; burial discussion requires an actual death. Neither claims to be the first birth or invents a monthly death count. |
| A specific nine-year-old appeared without a roster source | `st1_child` named an untracked child while births use a different simulation abstraction | The question comes from a young resident, with no invented age or parent. The event ID and choices remain intact. |
| Classic opened overcrowded with six working rooms | Source defaults to 25 residents and capacity 20, explaining the reported overcrowding | Preserve that classic baseline; the one-room, ten-survivor correction is specified below with explicit beds, storage and construction budget. |
| Artifact gains disappeared when inline numbers were removed | The old choice preview did not include story artifacts, honest proof or ending finality | Read-only effect previews now show artifact deltas, evidence, proof and campaign ending beneath the choice. Application rules are unchanged. |
| A coat appeared to confer an unexplained advantage | Mirrored cosmetic answers lacked an explanation of identical effects | Mark/kit copy explains recognition, permanent tattoo consent, three slots, and alternate wording with the same cost/outcome. Tattoos wait until W4. |
| Radio invented completed local events | Rotation was independent of actual patrols, curtains, bunks, prior calls and kitchen totals | All 26 bulletins are attributed regional notices or clearly unconfirmed reports. They do not certify local state or count as quests. No radio interrupts the premise/orientation. |
| Relay showed unrelated food imagery | Missing art fell through to `event_hash_mood`, which can choose hunger | Authored art mappings in the campaign pack cover the narrative pools. Relay and repair use `tools`; document mysteries use suitable existing dark/work plates. Registered bespoke art retains priority. |
| An ending contradicted an earlier information sale | Exchange ending said Marcel never sold knowledge, while `lc2_exchange_accepted` says he did | Endings describe the actual agreement without inventing continued privacy. Other endings no longer invent thirty climbers, every debt paid, or unobserved deaths. |
| Personal accounts contradicted a fresh campaign | Repeated four-paragraph speeches claimed years here, all curtains completed, infallible instruments, or previously heard signals | Thirty personal accounts and their matching dossier sections were rewritten around memories, losses, skills and human habits. Five Coney bios/hooks use the same account. |
| Old audio would contradict rewritten subtitles | Leader playback had no transcript match; radio/story rows still pointed to old takes | Event exact-match protection is retained. Rewritten radio/story rows are marked stale and cannot resolve audio; old leader takes are suppressed. Files remain intact. No audio generation occurred. |

All canonical event IDs, choice IDs, effect values, faction IDs, template variable
names and portrait bindings are retained. Story wording is not a source of numeric
terms: choice previews/receipts continue reading actual effects.

### Reviewed narrative surfaces

- Event pools: 49 base, 23 story, 20 leader consequences, 14 general pool, 5 station,
  8 tunnel, 9 deep, 3 fun-opening cards. All 131 bodies were rewritten. All 38 `by`
  branches received explicit prior-choice context. Five check-event intros were
  revised as well; their skill rolls and effects remain unchanged.
- Five leaders: all first contacts, five opinion bands each, territory/trade lines,
  pitches, replies and help exchanges. The Sisters are an independent growers'
  community, **not** a sixth rival faction or a synonym for the Synod.
- Personal narration: 30 story rows; matching backstory sections and five Coney
  biographies/hooks. Childhood and first-person testimony do not establish the
  date of this management campaign.
- Marks/kit: six marks and nine items; consent, origin, recognition, alternative
  answers, inventory and greetings. No tattoo is a hidden numeric buff.
- Evidence: all five fragments, their honest/dirty routes, three bunker orders and
  four final choices. The signal is evidence, not an automatic safety certificate.
- Endings: eight ending paragraphs, twenty leader-result paragraphs, truth summaries,
  twenty creed verdicts, twelve judgments, thirty fate templates and sixteen
  chronicle templates. Existing state-based selectors remain authoritative.
- Synthetic quests: charges, promises, mandates, creed selection and delayed emergency
  bills retain their own mechanical lifecycle. They are not faction-lore sequels.
  The global premise barrier covers synthetic cards too. Night expeditions and the
  network UI wait until W4 in new classic player runs; salvage opens in W3.
- Map/community descriptions, resident profiles, procedural pasts/keepsakes, night
  encounter strings and ambient/system cues were included in the content inventory.
  Self-contained setting descriptions are not treated as completed player deeds.
  The intentionally inactive RU drafts in `cutplan.json` and `who_holds_it.json`
  remain UI prototypes, not missing story translations silently enabled by this pass.

The exhaustive event/branch/art/prerequisite ledger follows this specification.
`narrative_content_inventory.json` additionally lists data surfaces, resident voices
and every radio bulletin. It is an audit ledger, not a replacement content source.

## World bible

**Place:** Coney Island, Brooklyn, in the surviving subway infrastructure of New York.
People still recognize the boardwalk, Stillwell, the Brighton line and municipal
offices. This is their ruined neighborhood, not an interchangeable fantasy dungeon.

**Known catastrophe:** the Silence cut power and public communications. Flooding,
smoke/dust, failed transport and unsafe surface approaches drove people into shelter.
Nobody at the opening can prove the complete cause. Do not invent a confirmed war,
supernatural curse, globally empty surface or precise universal death toll.

**The player:** the shift coordinator now responsible for this shelter. Authority
comes from residents accepting practical decisions. The player is not Bernie, a
city ruler, or an omniscient voice. The legacy `depot` simulation affiliation does
not mean the player is the Depot's political leader.

**The threat:** this station is a temporary refuge whose power, breathable air,
food and secure routes require work. Waiting for an unverified rescue is not a
plan. The larger mystery asks who prepared shelters in advance and who decided to
close the gates against others.

**Chronology:** weeks 1–40 measure the player's current watch. They are not an
assertion that the catastrophe happened exactly forty weeks ago. Before-Silence
memories are personal testimony; claims about current stores, deaths and construction
must come from state. The existing accelerated child-growth mechanic is a simulation
abstraction, not permission to write a newborn as a literal adult six weeks later.
The proposed origin campaign must keep children nonworking through its prologue;
longer maturation is a separate campaign-only balance decision.

| Group | Human need | Public offer | Price/conflict | Voice |
| --- | --- | --- | --- | --- |
| Depot / Bernie Shaw | Keep crews and infrastructure together | Repairs, parts, practical knowledge | Conceal responsibility for Stillwell | Tired foreman. Specific tools and people. Anger covers shame. |
| Iron Directorate / Lionel Abelard | Control supply and movement | Protection and equipment | Registration, compulsory rules, a surrendered resident | Exact, polite coercion. Calls a person a person when stating the demand. |
| Synod / Dorothy Chen | Care for frightened and sick people | Kitchens, sickrooms, belonging | Give up the surface hope; accept her authority | Calm, attentive, capable of both tenderness and control. |
| Free Exchange / Marcel Toussaint | Keep trade profitable and moving | Grain and routes | Accounts, leverage and saleable information | Warm merchant, frank about ownership and risk. Humor never hides the contract. |
| Lamplighters / Niki Ortega | Keep guides and travelers alive | Knowledge of unguarded routes | Food and recognition of the guides' labor | Short, direct, protective of her people. No magic relationship with darkness. |
| Sisters of the Garden | Protect crops and seed stocks | Food knowledge and seed exchange | Work and dependence on other growers | Practical cooperative; introduced as a community, not fabricated diplomacy mechanics. |

Minor groups are introduced at first use: the Breathers maintain air equipment;
the Moles are a hostile religious tunnel group; Showtime travels with entertainment
and gambling. Their names alone must never be the explanation of a choice.

## Sixty-second interactive opening

Use the actual bilingual cards in `data/narrative_campaign.json` as source text.
Target roughly 60–90 seconds including two acknowledgments; allow faster readers
to proceed immediately. Do not pad time, suppress saving or hide a skip option in
the eventual mode picker.

1. **0–20 seconds:** the station artwork and generator sound establish a recognizable
   place. Mara states what failed above, where this shelter is, and that the gates
   closed around whoever reached them. No relay emergency interrupts this premise.
2. **20–40 seconds:** name the player's job and immediate duty. The first button is
   accepting responsibility, not a lore quiz. Keep the visible goal on the HUD.
3. **40–60 seconds:** show the rough neighborhood/faction briefing. Distinguish help
   from obedience. Acknowledge that terms must be read before accepting a price.
4. **Next action:** reveal the first practical shelter task. In the implemented classic
   path this is the already-authored relay problem; in `from_one` it is air/water
   recovery. Controls help appears in context after the premise, not before it.

Current HUD act goals are bilingual, visible below the resource bar, and repeated
in the weekly forecast. The final implementation should add one concrete next task
under the act goal rather than a list of ten simultaneous tutorial obligations.

## From One Room campaign: implementation contract

Implemented in `sim/origin_campaign.gd`, `sim/narrative_director.gd`, `sim/game.gd`,
and `ui/story_flow_ui.gd` (verified by `sim/check_story_flow.gd`).

### Mode and save boundary

- Extend `Game.setup` with an optional origin argument whose **simulation default is
  `classic`**. Normalize `skip_prologue` to `classic`. Add a New Game picker with
  `From One Room` recommended for new players and `Classic` for experienced players.
- Store `campaign_origin`, monotonic `origin_phase`, completion flags and any rescue
  choice in the existing serialized flags dictionary. Validate their enum/range when
  the mode is implemented. Do not infer origin from room count or reinterpret old saves.
- An absent origin remains classic. Never convert a started game by deleting rooms
  on load. Existing seeds, NPC scheduling and legacy hash fixtures keep the classic path.
- Split campaign onboarding from `fun.enabled`. The player should not lose the premise
  or origin progression by disabling optional pressure mechanics.

### Initial state and budget

Start with exactly **10 named survivors**, including the three council roles and the
five Coney cast slots, Ruth and Nora. This gives ten adults without forcing the child character into essential machinery work. Keep identities and portrait
bindings. Start with one lit generator/core at level 1, cell 2. Other chambers are
unbuilt spaces, not functioning rooms or hidden production. Do not muster the classic
starting guard out of this tiny workforce.

The core contains temporary floor sleeping places and carried crates. Show them as
explicit temporary sources in the housing/storage breakdown; do not grant invisible
rooms. During the prologue, effective sleeping capacity is at least 10, with temporary
places reduced as actual bunks are built. Remove that supplement once the gate/platform
is restored and permanent capacity is sufficient.

Campaign-only starting stock target: food 18, air 12, materials 24, power 20, tokens 12.
Initial temporary storage targets: food 24, air 18, materials 40. Supplement only the
shortfall between real storage and these values; do not double-count storage. Remove
the supplement after phase 4, with a visible transfer preview before any overflow loss.

The live engine has one construction project at a time. Phase 2 therefore needs a campaign-only paired restoration: one paid project restores the adjacent food bay and bunks together at the night boundary. Keep the second room and its eight-material escrow in a validated `origin_project` flag. Preflight both cells, show both costs, and refund both on cancellation. Do not grant the bunks merely for reading a card. Phase 4 can restore the zero-cost platform as the gate task, then use the normal one-week radio project. This exception is confined to origin reconstruction; it does not add a second classic build slot.

Use existing room prices: filter 10, hydroponics 10, bunks 8, workshop 8, radio 12.
Total reconstruction cost is 48 materials, or 52 including the existing four-material
relay repair. Guaranteed, visibly sourced material receipts: 12 from an abandoned
maintenance cart in phase 2, 12 from an opened traction locker in phase 3, 6 from
gate debris in phase 4. Starting 24 plus those receipts equals 54, before workshop
production. The campaign is affordable without a lucky random event. Choosing the
existing relay debt route must reserve its six-material bill explicitly.

At ten adults, baseline food need is about four and air need about three per week;
use `WeekForecast` and actual staffing to display exact numbers. Do not assume a
room produces its maximum without workers. Have a campaign policy verify the budget
across seeds rather than tuning the legacy careful bot to play the tutorial.

### Four reconstruction phases

| Target | Scene and genuine player action | Room earned | Interface revealed | Completion gate |
| --- | --- | --- | --- | --- |
| W1, phase 1 | Mara opens an equipment locker. Choose a recovery approach, pay the filter cost, place the room and assign its first worker. Explain carried air and the hand-operated water point. | Air filter and serviced water point; no invented separate water currency | People, Power, Journal; contextual construction/staffing only | Filter actually completed and staffed. A card acknowledgment is insufficient. |
| W2, phase 2 | Recover the maintenance cart, allocate materials between food and sleeping space, then finish both projects. Show the first harvest and the first named person's real bunk. | Hydroponics and bunks | Food/housing breakdown, basic pump/quarantine controls | Both rooms complete and their previews are understood. Real food staff assigned. |
| W3, phase 3 | Open the traction locker and build a workshop. Decide who works there. The first paper arrives here, with a shelf to keep it on and a genuine option to destroy it. | Workshop | Salvage and repairs; evidence journal after the paper decision | Workshop completed, first document resolved. |
| W4, phase 4 | Clear gate debris, restore the platform and radio, test contact with one neighbor. The act goal becomes investigating the Stillwell order while keeping the shelter viable. | Platform/gate and radio | Subway network, night expedition planning, faction contact; marks only with their explanation | Working gate/platform and radio; transfer temporary beds/stores safely. |

The scene choices do not instantly award all these rooms. They authorize work using
the normal construction and staffing systems. First-use cards point to the actual
room/cell and preview its change. A room has an owner or worker the player already met.

Progress by **completed prerequisites**, not the calendar alone. A slow player who
has not finished air should not receive a demand to inspect a nonexistent workshop.
Weeks are pacing targets. Campaign resources may still run short, but forecasts and
named warnings must precede avoidable loss. Do not script an unavoidable early death.

Keep external conquest, surprise patrol demands and arbitrary resident departures
out of phases 1–3. The gate is genuinely closed. Once phase 4 completes, ordinary
external systems resume. Tutorial safety must have a visible boundary, not permanent
damage immunity. Keep manual save, settings, accessibility and language available.

### Current transition versus final origin UI

The applied classic-run transition reveals Power/People/Journal first; pump,
quarantine and optional emergency tools in W2; salvage/burn in W3; network, night
planning, personal marks and wall in W4; charges in W5. Keyboard access to network,
night planning, salvage and personal marks follows those gates. This is a transitional
calendar-based presentation rule, not the finished origin-phase system.

When `from_one` ships, replace those dates with the completion gates above. A player
selecting `classic`/`skip_prologue` should retain the classic grid and may elect to
show all tools immediately. The existing simulation fixtures must not opt into the
new campaign automatically.

### Exact file work for the origin implementation

| File | Required work |
| --- | --- |
| `sim/game.gd` | Origin setup branch, origin-specific roster/grid/stores/temporary capacity, progression at completed construction, external-system release boundary. Keep default setup and all legacy RNG streams unchanged. |
| `sim/narrative_director.gd` | Extend the current knowledge/causality contract with origin phases and reconstruction beats; prioritize context before consequences. |
| `sim/catalog.gd`, `data/narrative_campaign.json` | Typed origin definitions, phase requirements, bilingual task/outcome text and authored art bindings. |
| `ui/station.gd` | Mode picker, contextual build targets, phase-based tools and a compact next-task line. Do not disable saving or language changes. |
| `sim/week_forecast.gd` | Show real temporary capacity sources and expiry previews, with no simulation mutation. |
| `sim/save_game.gd` / import validation | Validate optional origin flags atomically. Mid-phase loading restores the exact phase, pending choice, construction and receipts. |
| `sim/check_narrative.gd` plus a future `check_campaign_origin` | Verify progression, no ghost rooms, resource ledger, all four phase save checkpoints, blocked premature actions, accessibility and source-of-capacity receipts. |

## Three-act spine and the 60–120 minute hook

**Act I, W1–8: Earn a home, then learn it is part of the gate system.** Meet the
survivors before using them as counters. W3's folder turns Stillwell from scenery
into a specific moral question. W6's creed demand tests who will decide the station's
rules. W7's guaranteed `narrative_gate_call` makes that question immediate: another
group is standing in water beside a gate powered from inside. The player pays for
a route survey, sends food and records testimony, or keeps their gate shut.

That call is applied now in narrative-enabled runs and retries until resolved. It
does not claim that an offscreen rescue already succeeded, does not require an
imaginary second paper, and does not end the campaign. Its completed choice becomes
a durable story fact. The next question is who powered that gate and who is inside.

**Act II, W9–27: Build evidence and workable alliances.** The Depot order, Directorate
ledger, Synod recording, Exchange packet and Lamplighter route are different kinds
of evidence, not five interchangeable collectibles. Honest routes require an actual
prior audience and trust. Dirty routes acknowledge the player's actual deal. City
Hall, Quarantine and the Observatory each answer one question and create one obligation.

**Act III, W28–40: Choose what the evidence is for.** The HUD names a future rather
than promising a reveal on an arbitrary click. Keep the implemented final-choice
gates exact: publish needs at least three proofs and `floor_published`; climb needs
hope 50 and Observatory trust or shelter; order needs the Floor handed over or
Directorate standing 50. Waiting remains available. Endings report the choice and
real consequences without inventing global control or a guaranteed safe surface.

Timing targets for first-time players: opening in the first minute; first room
decision by minute 5; first completed reconstruction by minute 10; four phases in
roughly 35–55 minutes; W6–8 climax around 60–90 minutes with a clear next expedition
available before minute 120. These are playtest targets, not measured results or
reasons to slow fast players artificially. Save-and-stop remains available at the hook.

## Editorial and localization contract

Write the actor, immediate problem and consequence before atmosphere. A resident can
be funny or evasive, but the card must explain what they want. Distinguish testimony,
rumor and verified evidence. Unknown causes remain unknown; they are not an excuse
for an unclear decision.

EN and RU are independently phrased. Avoid fake profundity, literal ledger metaphors
for abducted people, and promises disguised as flavor. Numeric costs belong in the
existing effect preview, not a second manually maintained number in prose. Use full
sentences to avoid dash punctuation. Proper place names can be described naturally
in Russian rather than replacing a hyphen with an illegal or awkward spelling.

Preserve substitution variables. Preserve the difference between a character's
memory and a narrator's factual claim. Never manufacture an event's prerequisite by
adding a sentence saying that it must already have happened.

## Voice and handoff

`audio/vo_manifest.json` now has 57 bilingual cues: the existing 48 gameplay cues plus
nine opening/faction/climax cues. The authoring validator's bounded count expanded
to accommodate that new category; ID, trigger, path, length, settings and punctuation
checks remain strict. New cues are **authored, not generated or connected to playback**.
`generation_authorized` remains false. Existing 96 gameplay Ogg files are untouched.

Full revised scripts and stale status are in `audio/narrative_recording_handoff.json`.
The per-language event recording differences are listed in
`audio/narrative_event_vo_rerecord.tsv` (181 existing takes require new recordings).
Do not overwrite recorded transcript metadata with new words and then play the old
file. Rerecording requires a separate authorized production pass. Text-only fallback
is intentional and must remain readable.

## Acceptance and remaining design work

Required offline checks: `python tools/validate_narrative.py`,
`python tools/validate_vo_manifest.py`, and `tools/check.ps1 -Checks check_narrative,check_audience`.
The narrative check covers premise order, saved intro resumption, completion versus
presentation, paper-before-Bernie, real birth/death conditions, follow injection,
the W7 hook, deferred tattoos, correct relay art and stale playback refusal.

Regression coverage also includes P87's unchanged 60 individual outcomes, save
integrity, event chains, fun systems, epilogues, existing VO assets, three station-life
packs, release UI and lifecycle cleanup. The old Terms and Who Holds It full-state hashes include dialogue and Coney biographies. They remain unchanged and execute against `sim/fixtures/narrative_legacy_text.json`, a test-only snapshot of historical display fields. Current gameplay effects, weights and rules are never restored from it. Current-wording UI, equivalence/resume checks and the live 60-seed P87 outcomes remain separate.

One existing non-narrative localization limitation remains: the governor comparison
panel's sixteen `govpick.*` helper keys deliberately have empty RU in the inherited
implementation. Its tested fallback menu remains available; this pass does not
claim to finish that separate UI localization pack.

Final evidence paths/counts are recorded in
`narrative_validation_20261116.md`. Rendered EN/RU opening previews were inspected at
1280×720; no text clipping or premature network button was observed.

The remaining implementation is the origin reconstruction mode above, not another
rewrite of the classic start. Validate it on seeds 1–60 and held-out 61–120, with
phase-by-phase reload comparisons, including paired-restoration escrow and cancellation. Keep classic P87 hashes unchanged. A live test
should ask players to identify their role, location, first task, each faction's
leverage and the reason for the W7 decision without reading a guide. Target at least
80% correct unaided explanations before treating the onboarding as complete.

## Exhaustive event ledger

Generated from the applied data. `completed` means a choice resolved; `audience`
means a leader conversation was answered. All new player events also sit behind
the completed opening/orientation barrier. Existing `needs`, triggered bunker
requirements, chain scheduling and check-room requirements continue to apply.

<!-- EVENT LEDGER -->

### `data/events.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `lamps` | W5–12 | room: hydroponics; present: mara; then lamps_next | `dark` |
| `refugees` | W6–40 | then refugees_next | `refugees` |
| `clog` | W1–40 | room: air_filter; present: mara; then clog_next | `rat` |
| `quarrel` | W1–40 | present: jonah, owen; then quarrel_next | `quarrel` |
| `preacher` | W3–40 | present: ellis; then preacher_next | `preacher` |
| `smuggler` | W4–40 | present: fran; then smuggler_next | `toll` |
| `rumble` | W6–40 | present: lila; then rumble_next | `flood` |
| `static` | W8–40 | present: june; then static_next | `headphones` |
| `market_food` | W2–40 | present: benny; then market_next | `market_next` |
| `desertion` | W1–40 | then desertion_next | `letter` |
| `wire` | W1–40 | present: mara | `dark` |
| `cough` | W8–40 | present: ruth; then cough_next | `cough` |
| `leak` | W2–40 | room: quarters; present: pete; then leak_next | `flood` |
| `nightshift` | W2–40 | present: hal | `brownout` |
| `ration` | W3–40 | present: owen | `ration` |
| `tools` | W3–40 | room: workshop; present: samira | `tools` |
| `bunks` | W4–40 | room: quarters; present: ada | `sleep` |
| `salt` | W5–40 | present: nora | `hunger` |
| `scrap` | W2–40 | present: vic | `scrap` |
| `overtime` | W4–40 | present: rob | `labor` |
| `hymn` | W3–40 | present: tess | `chapel` |
| `drill` | W5–40 | present: paul | `labor` |
| `lamps_next` | W1–40 | completed: lamps; present: mara | `lamps_next` |
| `refugees_next` | W1–40 | completed: refugees | `refugees` |
| `clog_next` | W1–40 | completed: clog; present: mara | `clog` |
| `quarrel_next` | W1–40 | completed: quarrel; present: jonah, owen | `quarrel` |
| `preacher_next` | W1–40 | completed: preacher; present: ellis | `preacher` |
| `smuggler_next` | W1–40 | completed: smuggler; present: fran | `smuggler_next` |
| `rumble_next` | W1–40 | completed: rumble; present: lila | `rumble_next` |
| `static_next` | W1–40 | completed: static; present: june | `static` |
| `market_next` | W1–40 | completed: market_food; present: benny | `market_food` |
| `desertion_next` | W1–40 | completed: desertion | `desertion_next` |
| `cough_next` | W1–40 | completed: cough; present: ruth | `cough` |
| `leak_next` | W1–40 | completed: leak; present: pete | `flood` |
| `toll` | W7–40 | then toll_next | `toll` |
| `toll_next` | W1–40 | completed: toll; then toll_last | `toll` |
| `toll_last` | W1–40 | completed: toll_next | `toll` |
| `knock` | W8–40 | present: leo; then knock_next | `knock` |
| `knock_next` | W1–40 | completed: knock; present: leo; then knock_last | `knock` |
| `knock_last` | W1–40 | completed: knock_next | `knock_last` |
| `loan` | W5–40 | present: benny; then loan_next | `loan` |
| `loan_next` | W1–40 | completed: loan; present: benny | `loan` |
| `stores_turn` | W4–40 | present: kim | `stores_turn` |
| `diesel` | W6–40 | present: mina | `dark` |
| `ration_coat` | W4–40 | present: chris, drew | `ration_coat` |
| `armband` | W9–40 | present: owen | `armband` |
| `two_portions` | trigger: None | present: kim | `two_portions` |
| `breathers_price` | trigger: None | opening barrier; existing eligibility | `breathers_price` |
| `the_list` | trigger: None | opening barrier; existing eligibility | `the_list` |

### `data/events_story.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `st1_first_paper` | W3–14 | opening barrier; existing eligibility | `dark` |
| `st1_counting` | W4–20 | opening barrier; existing eligibility | `dark` |
| `st1_names` | W8–26 | opening barrier; existing eligibility | `dark` |
| `st1_floor_rumor` | W6–24 | opening barrier; existing eligibility | `dark` |
| `st1_story_night` | W4–22 | opening barrier; existing eligibility | `dark` |
| `st1_child` | W7–26 | opening barrier; existing eligibility | `dark` |
| `st2_depot_honest` | W14–38 | completed: st1_first_paper; audience: depot | `dark` |
| `st2_depot_dirty` | W14–38 | completed: st1_first_paper; audience: depot | `dark` |
| `st2_dir_honest` | W16–38 | audience: directorate | `dark` |
| `st2_dir_dirty` | W16–38 | audience: directorate | `dark` |
| `st2_synod_honest` | W14–38 | audience: synod | `chapel` |
| `st2_synod_dirty` | W14–38 | completed: lc_synod_accepted; audience: synod | `chapel` |
| `st2_exchange_honest` | W14–38 | audience: exchange | `dark` |
| `st2_exchange_dirty` | W14–38 | audience: exchange | `dark` |
| `st2_lamp_honest` | W14–38 | audience: black_flag | `tools` |
| `st2_lamp_dirty` | W14–38 | audience: black_flag | `tools` |
| `st3_floor` | trigger: approach_floor | completed: st1_first_paper | `dark` |
| `st3_quarantine` | trigger: approach_quarantine | opening barrier; existing eligibility | `dark` |
| `st3_observatory` | trigger: approach_observatory | opening barrier; existing eligibility | `dark` |
| `st3_decision` | W34–38 | completed: st1_first_paper | `dark` |
| `st1_dosimeter` | W6–34 | opening barrier; existing eligibility | `dark` |
| `st1_substation` | W10–28 | opening barrier; existing eligibility | `tools` |
| `st2_scrap_iron` | W12–32 | opening barrier; existing eligibility | `dark` |

### `data/events_leaders.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `lc_depot_accepted` | answer depot; [3, 10] weeks later | audience: depot | `dark` |
| `lc_depot_refused` | answer depot; [3, 10] weeks later | audience: depot | `dark` |
| `lc_directorate_accepted` | answer directorate; [3, 10] weeks later | audience: directorate | `dark` |
| `lc_directorate_refused` | answer directorate; [3, 10] weeks later | audience: directorate | `dark` |
| `lc_synod_accepted` | answer synod; [3, 10] weeks later | audience: synod | `chapel` |
| `lc_synod_refused` | answer synod; [3, 10] weeks later | audience: synod | `chapel` |
| `lc_exchange_accepted` | answer exchange; [3, 10] weeks later | audience: exchange | `dark` |
| `lc_exchange_refused` | answer exchange; [3, 10] weeks later | audience: exchange | `dark` |
| `lc_lamp_accepted` | answer black_flag; [3, 10] weeks later | audience: black_flag | `tools` |
| `lc_lamp_refused` | answer black_flag; [3, 10] weeks later | audience: black_flag | `tools` |
| `lc2_depot_accepted` | answer depot; [14, 24] weeks later | completed: lc_depot_accepted; audience: depot | `dark` |
| `lc2_depot_refused` | answer depot; [14, 24] weeks later | completed: lc_depot_refused; audience: depot | `dark` |
| `lc2_directorate_accepted` | answer directorate; [14, 24] weeks later | completed: lc_directorate_accepted; audience: directorate | `dark` |
| `lc2_directorate_refused` | answer directorate; [14, 24] weeks later | completed: lc_directorate_refused; audience: directorate | `dark` |
| `lc2_synod_accepted` | answer synod; [14, 24] weeks later | completed: lc_synod_accepted; audience: synod | `chapel` |
| `lc2_synod_refused` | answer synod; [14, 24] weeks later | completed: lc_synod_refused; audience: synod | `chapel` |
| `lc2_exchange_accepted` | answer exchange; [14, 24] weeks later | completed: lc_exchange_accepted; audience: exchange | `dark` |
| `lc2_exchange_refused` | answer exchange; [14, 24] weeks later | completed: lc_exchange_refused; audience: exchange | `dark` |
| `lc2_lamp_accepted` | answer black_flag; [14, 24] weeks later | completed: lc_lamp_accepted; audience: black_flag | `tools` |
| `lc2_lamp_refused` | answer black_flag; [14, 24] weeks later | completed: lc_lamp_refused; audience: black_flag | `tools` |

### `data/events_pool.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `inez_count` | W6–30 | present: inez | `dark` |
| `leo_torch` | W10–34 | present: leo, samira | `dark` |
| `fran_crate` | W8–34 | present: fran | `dark` |
| `birth` | W8–36 | real birth within 2 weeks | `dark` |
| `graves` | W10–36 | actual deaths ≥ 1 | `dark` |
| `ration_card` | W6–34 | opening barrier; existing eligibility | `hunger` |
| `wet_boots` | W10–34 | opening barrier; existing eligibility | `dark` |
| `quiet_letter` | W6–36 | opening barrier; existing eligibility | `dark` |
| `old_diary` | W8–36 | opening barrier; existing eligibility | `dark` |
| `coney_errand` | W8–30 | present: chris | `dark` |
| `maggie_salt` | W6–34 | present: mina | `hunger` |
| `bait_throw` | W8–34 | present: kim | `dark` |
| `barnum_cabinet` | W10–36 | present: drew | `dark` |
| `sylvia_tide` | W8–36 | opening barrier; existing eligibility | `dark` |

### `data/station_life_events.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `chalk_marks` | W2–40 | present: fran | `dark` |
| `silent_car` | W4–40 | present: leo | `dark` |
| `mold_cart` | W3–40 | room: air_filter; present: ada | `dark` |
| `shift_trade` | W5–40 | present: vic | `dark` |
| `pickle_stamp` | W6–40 | present: samira | `dark` |

### `data/tunnel_life_events.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `wet_bunk` | W3–40 | room: quarters; present: nora | `sleep` |
| `vent_prayer` | W5–40 | present: ellis | `chapel` |
| `crate_blank` | W4–40 | present: benny | `dark` |
| `filter_mesh` | W3–40 | room: air_filter; present: mara | `tools` |
| `shelf_feud` | W2–40 | room: quarters; present: tess, vic | `quarrel` |
| `fever_lamp` | W4–40 | present: hal, ruth | `tools` |
| `count_short` | W3–40 | room: workshop; present: hal | `dark` |
| `cold_rail` | W5–40 | present: owen | `dark` |

### `data/deep_life_events.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `rust_water` | W2–40 | present: inez | `dark` |
| `shoe_gate` | W3–40 | present: june | `dark` |
| `belt_squeal` | W4–40 | present: pete | `tools` |
| `synod_sheet` | W5–40 | room: quarters; present: lila | `chapel` |
| `side_door` | W6–40 | present: jonah | `dark` |
| `frost_glass` | W3–40 | present: paul | `dark` |
| `name_scrubbed` | W4–40 | present: benny | `dark` |
| `twin_marks` | W7–40 | present: tess | `dark` |
| `warm_smell` | W5–40 | present: mara | `dark` |

### `data/fun_opening.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `fun_open_w1_relay` | W1–40 | opening barrier; existing eligibility | `tools` |
| `fun_open_w2_signal` | W1–40 | opening barrier; existing eligibility | `dark` |
| `fun_open_relay_arrears` | W1–40 | opening barrier; existing eligibility | `tools` |

### `data/events_checks.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `queens_expedition` | W6–40 | opening barrier; existing eligibility | `expedition` |
| `garden_mold` | W6–40 | opening barrier; existing eligibility | `cough` |
| `moles_vents` | W6–40 | opening barrier; existing eligibility | `moles` |
| `generator_sabotage` | W6–40 | opening barrier; existing eligibility | `brownout` |
| `showtime_betting` | W6–40 | opening barrier; existing eligibility | `showtime` |

### `data/narrative_campaign.json`

| ID | Existing schedule | Narrative dependencies | Art plate |
| --- | --- | --- | --- |
| `narrative_silence` | W1–40 | opening barrier; existing eligibility | `dark` |
| `narrative_neighbors` | W1–40 | opening barrier; existing eligibility | `dark` |
| `narrative_gate_call` | W1–40 | completed: st1_first_paper | `dark` |
