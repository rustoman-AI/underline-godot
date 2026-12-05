# Development audit, November 15, 2026

## Scope

Local working copy of rustoman-AI/underline-godot, based on b6f4af3 (P87 Marks & Kit).
Existing uncommitted animation, art, import, project and export changes were preserved.
This is a first engineering pass, not Steam release certification or a visual playthrough.
The owner authorized continued local development while Steam tax information is pending.
No upload, publishing, paid generation or Steam account changes were performed.

## Fixed

1. **Language changes could lose progress after a failed save.** The settings screen
   previously ignored the autosave result and reloaded the scene. It now saves before
   changing any language or resume settings and keeps the live run open on failure.
2. **Save errors were silent.** Autosave and manual save failures now show a localized
   warning with a retry instruction. Returning to the main menu stops when saving fails.
   Weekly play can continue after a write failure, and saving can be retried.
3. **The final weekly tick was not autosaved.** The normal end-turn path saved only
   while `game.over` was empty. It now also saves terminal states. The raid-share
   continuation path also saves when resuming dawn produces an ending.
4. **The combat regression fixture predated salvage and listening gates.** It now
   supplies the blueprint required for armor and intel 2 required for a raid. Actual
   armor effects, raid casualties, assault and breach assertions remain in place.
5. **A Russian Synod ending violated the existing no-dash content rule.** Rephrased
   the final sentence without changing its meaning. Audience checks now pass.

## Verification

- New `sim/check_save_ui.gd` exercises the actual station UI with a deliberately
  blocked temporary save path. It checks language, reload settings, exact run state,
  visible feedback, menu behavior, successful retry, and a final-turn ending restored
  from autosave. All assertions pass.
- `check_save`: passes with 107 resume checkpoints, legacy migration, corrupt-slot
  recovery, failed writes and player-slot preservation.
- `check_slice`: passes, including combat after updating the fixture.
- `check_audience`, `check_music`, `check_release_rfix`, `check_epilogue` and
  `check_playtest`: pass on isolated reruns.
- The broad initial sweep exercised the 52 pre-existing `check_*.gd` scripts. It was
  diagnostic: default `user://` writes were blocked by this workspace's filesystem
  restrictions, producing false save/settings/logging failures. Isolated reruns
  resolved the save, music, score-record and playtest-log failures.
- P87's existing Marks & Kit gate reports 60/60 seed outcomes matching its master
  baseline, with 20/60 careful runs lost. Salvage and station-life checks also report
  20/60 and pass their 15–35% corridor. Simulation balance was not changed.
- Some UI checks report resource/RID leaks during headless shutdown. Passing functional
  assertions do not resolve these diagnostics; investigate lifecycle cleanup separately.

## Repeatable checks

From Windows PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1
```

The default runs save UI, save integrity, release UI, music and P87 checks. Set `GODOT`
to use a different console executable. All output, JSON results and per-check APPDATA
folders stay under `build/checks/`. The runner restores its environment afterwards.
It records shutdown diagnostics separately from assertion failures and retains Windows
process handles so exit codes are reliable.

```powershell
# Broader diagnostic inventory; known historical failures remain visible.
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1 -All

# Selected checks in PowerShell:
& ./tools/check.ps1 -Checks check_slice,check_audience,check_epilogue,check_playtest
```

## Remaining findings and development order

1. **Reconcile balance criteria before tuning.** `bot_run` still caps careful losses
   at 30%, while P87 and recent content gates accept 15–35%. `check_balance` reports
   only 20/30 careful seeds meeting its resource/population/shortage criteria (28
   required). These need a current design decision and seeded diagnosis; changing
   thresholds merely to turn the suite green would hide the disagreement.
2. **Retire incompatible historical pack assumptions.** Night-runs and named-lives
   checks assert older loss baselines. Deep-life and tunnel-life checks reject content
   and UI systems that subsequently shipped. Charges and line-wall fixtures enable
   strict action auditing even though the current careful bot intentionally skips
   actions. Modernize fixtures while retaining meaningful gameplay coverage.
3. **Audit remaining UI expectations against current behavior.** Clarity reports
   map framing, hub-art and action-visibility disagreements, plus card positioning
   failures. Party-away expects the old Russian badge text. These have not been
   classified as player bugs versus stale snapshots by this pass.
4. **Run rendered UI QA.** Pressure-rings explicitly requires a renderer and fails
   under `--headless`. Verify map overlays, scale, modal placement, EN/RU text and
   the owner's uncommitted worker animations in a rendered run.
5. **Then develop the next gameplay increment.** Use the current feedback log and
   design frame to choose a focused station-management improvement after the
   balance and UI baseline is reliable. Keep schema migrations and the existing
   deterministic save checks intact. Steam approval does not block this work.

The full suite is not green. No release-readiness claim is made.
