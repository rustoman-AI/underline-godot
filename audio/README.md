# Fun upgrade voice handoff

The 48 rows in `vo_manifest.json` are authored EN/RU lines. This is not a request to
generate audio. No model, provider voice IDs, API key or generation job is included.
Settings are audition preferences; production must validate supported settings for
the approved provider/model before sending requests. Do not infer a specific actor,
accent, gender or real person's voice from a speaker archetype.

## Delivery contract

- One short, restrained take per line per language, with urgency rather than shouting.
  Keep engineer practical, medic calm, scout alert, captain controlled, narrator spare.
- Obtain explicit authorization and an agreed budget before paid generation. Keep
  secrets in the existing local environment only; never print or persist them.
- Final assets are real Ogg Vorbis files at each row's exact `output_path_en` and
  `output_path_ru`. An MP3 response renamed `.ogg` is not acceptable. Match the
  project's accepted VO loudness and check true peak, clipping, leading silence,
  intelligibility and EN/RU pronunciation against existing accepted takes.
- Preserve generated originals outside the runtime asset directories. A rejected
  take must not replace an accepted file until reviewed. Cache is local and ignored
  at `audio/.vo_cache.json`; it must never contain credentials or request headers.
- After approval, create `data/vo/fun_upgrade.json` with the runtime format
  `{ "lines": [{ "id", "type", "en", "ru", "audio_en", "audio_ru" }] }`.
  Map `text_en` to `en`, `text_ru` to `ru`, and the output paths to the audio fields.
  Use a new type `fun_cue` plus a small trigger adapter in `sim/voice.gd` and
  `ui/station.gd`; the authoring file is not scanned by `Voice.load_all()`.
- Subtitle text must exactly match the approved take. The existing event VO uses
  exact-text matching. Do not attach this new cue to an unrelated event body.

## Trigger adapter contract

All `trigger_event` values are proposed semantic keys, not existing Godot signals.
Bind them in the implementation packet, after the simulation commits the relevant
result. Each committed receipt has a unique ID; queue a cue only once for that receipt.
Never emit from rendering, previews, resizing, map opening or language refresh.

| Prefix | Binding |
| --- | --- |
| `dawn.opening.*` | The selected opening card, after it is committed and first shown. |
| `dawn.hook.*` | The one selected truthful report hook. Quiet filter cue requires an available filter-repair goal; otherwise use an unvoiced, truthful opportunity. |
| `raid.launch.*` | One cue after a successful send, with named-risk taking priority over intel and generic launch. Never play all three. |
| `raid.return.*` / `raid.share.*` | Injury cue wins over clean-return cue; raid-share speech waits until the share card is actually shown. |
| `breach.*` | Successful crafting, confirmed use, opened passage or consumed charge. Pick the most relevant cue if several share one receipt. |
| `pressure.surge.*` | Exact saved Second Wind outcome. Engineer variant only when the selected resident is an engineer; injury-prevented only when a new injury was actually prevented. |
| `pressure.breakdown.*` | Exact saved breakdown and actual room/cargo loss. |
| `shortage.*` | Threshold entry or recovery, with hysteresis and existing cue cooldowns. Never repeat every frame or every week while still critical. |
| `ending.*.sealed` | Match the actual final `Game.over` value and sealed ending. The forty-week time cue requires a 40-week campaign. These six lines are a subset; keep existing cues for capital/order/other endings. Never substitute a new ending. |
| `emergency.*` | Successful activation or newly applied debt. No speech for a failed action or repeated load. |
| `expedition.depth.*` | Committed depth offer/push, completed extraction or a blueprint actually banked. One cue per display, rare-loot confirmation wins over generic return. |

Queue at most one new short cue per displayed card/report. Existing spoken events
and leader dialogue take priority; discard stale ambient cues rather than interrupt
them. Do not block gameplay for audio. Respect mute, VO skip and reduced-motion
preferences. Missing audio leaves the localized subtitle and creates no simulation
changes. Returning to an acknowledged receipt or loading its save must not replay it.

## Verification

```powershell
python tools/validate_vo_manifest.py
```

The validator checks 35–50 bilingual cues, all required fields, stable unique IDs,
trigger coverage, exact output paths, short strings, writing systems, settings ranges,
and ASCII/Unicode dash prohibition. It reads only this manifest. It does not inspect
environment files, download audio or call paid services.

Before runtime integration, run `sim/check_audience.gd` for the existing game text,
then extend `sim/check_event_vo.gd` and add trigger-adapter checks for missing files,
exact subtitles, priority, cooldown, repeat/load deduplication and locale switching.
The standalone manifest is not covered by the audience gate until it is imported.

Design, code locations, persistent-state contract and balance targets are in
`docs/fun_upgrade_spec.md`. Local work predating this handoff remains in the workspace
and in the named Git preservation stash; do not discard that stash during delivery.
