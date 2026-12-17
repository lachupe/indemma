# Archive: finished work, not instructions

Nothing here is a live workspace or a rule. These files are kept because code, tests, data stamps, docs or open
tickets still cite them as the reason or the study behind something. Rules that still hold are in
[docs/current](../../current/) and [decisions](../../decisions/current-project-decisions.md). The rest of each finished
workspace (hand-overs, status files, step logs, helper scripts) was deleted on 2026-10-30 (AGT.5, FEAT.135); `git log
--diff-filter=D -- docs/tasks/<name>/` finds it.

| Folder | Why it is kept |
|---|---|
| `height-field/` | SPEC.md and the step, rules, render, feature and entrance notes are cited from `src/`, `tests/`, `tools/` and open tickets (FEAT.115, 141, 86, FIX.246) |
| `space-model/` | DESIGN.md is the schema-4 space model cited from `src/`, `tests/` and FEAT tickets; the miniature study and rekey map serve FEAT.118, 119, 73 |
| `world-scale/` | SCALE.md is the analysis behind open FEAT.104 |
| `misty-block-ship/` | SHIP.md is stamped into `data/world/bake.json` and `pandora_areas.json` and cited by two tests |
| `imports-before-1012/` | The 217 records imported before 2026-10-12 (IDs 1.x-11.x, G.x, R.x, LEGACY-*), moved here on 2026-12-01 at the user's word ("1 Yes, please" to archiving them): kept readable, out of the ticket counts and `task_index.py`; their IDs are not reused |
| `project-setup/` | `triage-evidence.json` is read by `tools/migrate_tasks.py` and its test |
| `history-rewrite/` | `h1-commit-map.txt` maps commit ids before the 2026-10-22 history rewrite to the new ones |

Data files that stamp an old path (`data/world/bake.json`, `data/world/pandora_areas.json`, `data/overlays/*_hand.json`
and `heights_hand.json`) still say `docs/tasks/height-field/`, `docs/tasks/space-model/` or
`docs/tasks/misty-block-ship/`: add `archive/` after `docs/tasks/`. They are strings written into generated or hand
files and stay as written (changing them would change the files).
