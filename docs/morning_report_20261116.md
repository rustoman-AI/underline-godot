# Morning report: November 16

**Playable build ready. Final verified coverage: 75/76 checks pass; one balance decision remains.**

Launch [Underline.exe](C:/Users/V/Desktop/Underline_Godot/build/en/windows/Underline.exe).
Keep `Underline.pck` beside it. Portable archive: `build/en/Underline-en-windows.zip`.

- Save schema 28, all 96 playable EN/RU Ogg voices, and custom UI art are packed.
- The final executable launches successfully with Vulkan. The actual exported pack also passes an OpenGL smoke test, loading every voice and custom icon, rendering EN/RU screens, and round-tripping a save.
- Pack, output folder and portable archive contain zero environment files, credentials, VO caches or tool directories. Pack inspection: `build/windows_build_verification.json`. Final runtime logs: `build/overnight-final-pack.out.log` and `build/overnight-playable-launch.log`; corresponding stderr files are empty. `check_release_rfix` passes.

| Coverage across all 76 checks | Before | After fixes and verified reruns |
| --- | ---: | ---: |
| Passing | 52 | 75 |
| Failed | 22 | 1 |
| Timed out | 2 | 0 |

The complete final sweep initially returned **68 pass, 8 fail**, including six shutdown-leak failures. Complete targeted reruns resolved those six. Living's full 60-seed off/on/reduced-motion comparison completed with **zero mismatches**; its remaining draw, performance, EN/RU layout, state-immutability and teardown sections were rerun after the icon-loading fix with `--skip-parity`. The long parity loop was not repeated for that presentation-only change. Feel completed all four 60-seed modes and its remaining assertions successfully.

Evidence: `build/overnight-baseline-results.json`, raw sweep `build/checks/20261116-001911-23312/results.json`, and consolidated `build/overnight-final-results.json`, which retains original results and rerun paths. **Zero remaining leak diagnostics** in the verified results. The full suite is still intentionally red on `check_balance`.

Fixed detached HUD controls, tooltips and test stubs; stopped audio and tweens; released art caches and hardware cursors; removed callbacks to freed notices; and modernized old schema, badge, pack, bot and layout assumptions. Forecasts now include training, merged rooms, perks, goods and spoilage. A cold brownout-icon load caused a roughly 27 ms lighting spike; preparing it during scene setup reduced the measured cost to **0.117 ms average, 0.161 ms worst**, under the unchanged 0.6/2 ms limits.

The runner now uses actual engine process handles, isolated player data, bounded timeouts and leak-sensitive results. Future sweeps run the timing-sensitive living check exclusively. Original 60-seed parity coverage and all P87 reference hashes remain intact.

**Decision after your live playthrough:** `check_balance` still passes only 20/30 careful seeds against its unchanged 28/30 requirement. Decide whether population above 70 and reserves above five weeks are hard failures or efficiency observations, and whether a separate standard bot should recover food supply more aggressively. Seeds 23 and 30 expose the legacy bot's two-hydroponics recovery ceiling. Exact shortages and causes: [balance findings](audit/balance_seed_findings_20261116.md). No thresholds or reference hashes were fabricated to pass this gate.

Balance data, simulation, bot policy and save implementation match the frozen start of this pass. The obsolete careful-loss ceiling was reconciled to the already documented shared 15–35% corridor.

Privacy/status: no paid APIs, no `.env` contents read, and no push. Git checks confirm **zero protected secret/cache files tracked and zero files staged**; ignore rules remain active. Local art/code changes are preserved. The working tree intentionally contains uncommitted development work, rather than being empty. Proof: `build/overnight-preservation-proof.json`.
