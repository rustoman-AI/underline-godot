# Narrative pass validation

November 16, 2026. Companion to `narrative_and_onboarding_audit.md`.

## Playable delivery

Launch `C:\Users\V\Desktop\Underline_Godot\build\en\windows\Underline.exe`.
Keep the adjacent `Underline.pck` with it. The language setting supports EN and RU.
The distributable archive is `build/en/Underline-en-windows.zip`.

The build contains the revised premise, faction orientation, event prerequisites,
first-document guarantee, Week 7 call, act goals and progressive classic-run tools.
The ten-survivor, one-room origin is **specified, not implemented**. The playable
station still starts with six rooms. Existing unflagged saves retain classic scheduling.

`build/windows_build_verification.json` records 3,574 pack entries, all 96 existing
gameplay Ogg files, custom art and zero forbidden paths. The shipped pack was mounted
and exercised directly: save schema 28, 96 playable Ogg streams, custom icons and a
save round trip passed (`build/narrative-final-smoke.out.log`). The actual release
executable launched and exited normally with empty stderr.

The packaged narrative preview exercised the real Begin path and first autosave,
rendered EN/RU at 1280 by 720, checked the opening card, hidden network tool and
visible act goal, then checked that a classic run restores its controls. Exit 0,
empty stderr (`build/narrative-packed-preview.out.log`). Both screenshots were
visually inspected under `build/narrative-packed-preview-userdata/Godot/app_userdata/Underline/narrative_preview/`.

## Check results

**17 distinct targeted gates pass, with no shutdown leak diagnostics.** This is
a targeted narrative regression pass, not a new run of the entire `-All` suite.
`build/narrative-final-results.json` consolidates the latest result for each gate
and links each original results file. The initial fourteen-check batch had twelve
passes and two failures; the epilogue punctuation and stale spoken-line fixtures
were corrected and both complete gates rerun successfully. Clarity now explicitly
uses its fully unlocked classic fixture; narrative tool reveal has its own check.

Passing gates: audience, narrative, event chains, event VO, marks/kit, save,
station life, tunnel life, deep life, chrome nits, lifecycle, release fix, epilogue,
fun upgrade, clarity, Terms Remembered and Who Holds It.

Evidence directories under `build/checks/`:

| Run | Evidence |
| --- | --- |
| `20261116-075236-9480` | Initial fourteen gates, including P87 and saves |
| `20261116-080008-22712` | Corrected epilogue and fun upgrade reruns |
| `20261116-081115-23160` | Clarity rerun; earlier Terms failure superseded below |
| `20261116-081257-39796` | Final Terms Remembered pass |
| `20261116-081421-27824` | Final narrative, audience and release checks |
| `20261116-082304-32652` | Final Who Holds It pass |

Current-prose P87 preserves all **60/60 original seed outcomes**, including its
20/60 losses. Save verification covers 107 checkpoints. Terms and Who Holds It
retain their original full-state hash constants and RNG expectations. Those two
historical cohorts use a test-only historical prose fixture because their hashes
include serialized dialogue; they still use current simulation effects and rules.
Current-prose UI, equivalence/resume and P87 tests remain separate.

Both required authoring checks pass:

* `python tools/validate_narrative.py`: 139 events, 132 rules, acyclic prerequisite
  graph, bilingual prose and explicit art mappings.
* `python tools/validate_vo_manifest.py`: 57 bilingual cues, valid unique IDs,
  triggers, settings and paths, no dash punctuation.

`check_audience` also passes. No balance thresholds or historical hash constants
were changed. The earlier strict 20/30 careful-seed balance failure remains an
existing engineering/design issue; this report does not claim it is fixed.

## Recording and implementation handoff

The manifest adds nine opening/faction/climax cues to the existing 48. New cues are
authored only, not generated or wired to playback. The 96 existing gameplay Ogg
assets remain intact. Stale event/leader/radio/story recordings are muted when
they disagree with rewritten text. `audio/narrative_recording_handoff.json` contains
298 bilingual script entries; `audio/narrative_event_vo_rerecord.tsv` lists 181
stale event-language takes. No paid service or voice generation was invoked.

Next implementation work is the specified one-room reconstruction mode, including
its temporary beds/storage, paired construction escrow, action-based unlocks and
held-out seed testing. Its opening population and pacing require live playtesting.
The inherited sixteen governor comparison helper keys remain untranslated in RU;
the existing fallback menu remains covered by tests.

## Workspace protection

Final checks found zero tracked protected secret/cache paths and zero staged files.
`.env`, the voice cache and Godot export credentials are ignored. No secret file
was read or modified, no paid API was called, and nothing was pushed. The existing
dirty working tree was preserved; 610 entries were present at the final status
check before this report was added. It is intentionally not represented as clean.
