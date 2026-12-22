---
id: "FEAT.718"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Scripts"
verification: {"test": "no retired name in use, joined tools unchanged, quick gate green"}
topic_plan: "self"
fast_check: "tests/test_vocab_parity.py"
deep_check: "tools/quick_gate.sh"
landed: "cb297ac247ed 2026-12-22"
stage: "handed-over"
branch: "fix/718-usage-merge-1222@9c78b588cac525b0a1798aa0427f41dc9111789f"
worktree: "tools-sweep-718-587a29"
stage_note: "Handed over without a green single gate, by the coordinator's freeze d0a9c3f67b93. The one gate run on this SHA had long_frames_smoke added and FAILED on that smoke alone (older red, FIX.1498); its 14 Python modules passed. The plain landing gate was not run: the package gate must be green."
assignment: {"session": "72ac41ca-b99c-4a1e-ab1d-e227e0e85303", "name": "Scripts", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "tools-sweep-718-587a29", "branch": "fix/718-usage-merge-1222@9c78b588cac525b0a1798aa0427f41dc9111789f", "started": "2026-12-22T16:13:09Z"}
implementers: ["72ac41ca-b99c-4a1e-ab1d-e227e0e85303", "9529373c-d0f6-52ef-9ab8-ba77213a3f0d", "Scripts", "Scripts sweep", "Tools sweep laptop", "mume-9e"]
review: {"reviewer": "fresh indemma-reviewer agent a7e034ce28f1ebe59", "model": "opus", "day": "2026-12-22", "sha": "9c78b588cac5", "verdict": "land", "check": ["test_model_census.py", "test_room_key_stable.py", "scripts_compile_smoke"], "source": "FEAT.718-review-2026-12-22.md, rounds 1 to 3, in the shared notes folder", "held_by": ["fresh indemma-reviewer agent a7e034ce28f1ebe59"], "answers": "Same reviewer, round 3: the second copy is deleted, the release, door fit, census and audit tests are green; long_frames_smoke is red before FEAT.718 too and no longer blocks (FIX.1498). Condition: the package holding this SHA has a green landing gate.", "topic": {}, "recorded_by": "72ac41ca-b99c-4a1e-ab1d-e227e0e85303"}
---

# FEAT.718 — Retire unused tools, join duplicate ones and remove finished proofs of concept
## Goal and scope

Request: the user, 2026-12-22: "Review inventory of all the scripts and tools we have. Retire unused. Join duplicate. Throw away or arhive POC's"
Outcome: scripts under `tools/`, `bake/tools/` and `services/` were inventoried (801 files, about 218,000 lines). A script is
retired when no code, bake step, skill or manual page needs it, its work is finished, and no open ticket needs it. Git history is the archive.
Constraints: AGENTS.md principle 1 (one owner, the old path deleted); ADR 0222 and 0371 (tools-only proof and independent review).
Excluded: the bake's own duplicate functions (a change there wakes bake steps) and files an open branch is changing.

Fact and owner: none (tooling, decides no game fact)

## Acceptance

- No code, test, current doc or skill imports or tells anyone to run a retired script.
- Each joined helper has one copy, and the joined tools give the same output as before.
- The quick gate is green.

## Validation

`tests/test_task_migration.py`, `tests/test_vocab_parity.py`, `tests/test_tools_outputs_not_in_docs.py`, `tests/test_world_io.py`,
`tests/test_room_key_stable.py`, `tests/test_model_census.py`, `tests/test_release_delta.py`, `tests/test_release_packer.py`,
`tests/test_release_publish.py`, `tests/test_release_same_build.py`, `tests/test_door_fit.py`, `tests/test_project_audit.py`

## Decisions and evidence

- Evidence: references from code, docs, skills and tests, plus the commands of 3,379 agent sessions on the test machine.
  The laptop's sessions were not readable there.
- Retired: 63 scripts with 3 tests, 2 prompt files and a proof report; `git diff --diff-filter=D --name-only origin/main...tools/retire-unused-1222` lists them. Groups: retired doors, finished one-off migrations and
  map-edit planners, the readings dry runs and statistics, the log survey, the MPFB body trial, closed-ticket censuses and probes.
- Joined: glb reader (`tools/doorway_openings.py reader()`), model usage parts (`tools/model_usage_merge.py` into `tools/model_census.py`, `--usage` repeated),
  release checksum (`tools/release/packer.py sha256_of()`), probes' route and pipeline count (`tools/lib/probe_route.gd`),
  `chars_name()` (`tools/room_mobs.gd`). `tools/deck_surfaces_probe.gd` gave way to `tools/flicker_census.gd`.
- Proof: `doorway_openings.table()` and `model_doors.table()` are byte-identical before and after on the same assets.
- Kept, not certain: `tools/igpu_rerun.sh`, `tools/hud_probe.gd`, `tools/pipeline_cache_check.py` (laptop use not visible), `tools/rename_repos.py`, `tools/fix915_rekey.py`, `tools/readings_contradictions.py`.
- Left for others: `tools/side_drawer_census.gd` (branch `tools/test-review-1221`), `_nudge_ground_outward()` in the house lab crowns (House kit),
  `key_of()` in the MumeDB and wiki importers, the bake's own copies (`rock_texels`, `shared_side`, `dist_points`).
- Found: `tools/model_doors.py --check` fails before and after this change: `data/model_doors.json` lacks rows for installed models.

- Review 2026-12-22 (fresh reviewer, 447cbd1c5b): hold. Fixed: two more route finder copies, stale help naming `spaces.gd`, a test for
  the usage parts, a leftover comment, the count above.
- Left because the bake reads them: the `_comment` lines of `data/overlays/layout_hand.json` and `readings.json` that name retired doors,
  the mention of `log_windows` in `bake/shared/paths.py`, and `data/world/readings/cloud/place-readings/places.tsv`, whose writer is retired.
- `docs/setup.md` conflicts with `docs/compaction-1222`, `docs/installing-1221` and `docs/cleanup-1221`: whoever lands second resolves it.

- Web version, 2026-12-22: asked "should the web version of the game go?", the user answered "Yes, for now". `run-web.sh`,
  `tools/export_web.sh` and `tools/serve_web.py` are deleted. The `Web` preset in `export_presets.cfg` and the client's
  `has_feature("web")` checks stay, so restoring the three files brings it back.

## Handoff / resume

Updated: 2026-12-22
Implemented: branch `tools/retire-unused-1222`
Validation: the Python tests above pass; import and quick gate pending
Next action: import (writes `tools/lib/probe_route.gd.uid`), gate, independent review, hand over
Blockers / unverified: Godot slots busy with the v0.3.0 release build

## Independent review 2026-12-22

Fresh reviewer, tools/retire-unused-1222 @ 66f3e8e729: land once the import and quick gate are green. The earlier hold (447cbd1c5b) is resolved in 2b12396126. Not blocking: tools/research/log_rules_seed.py reads stored logs-survey results; remaking those needs the retired log tools from git history. tools/exits_today.gd names tools/readings_dryrun_today.gd, gone before this branch. Limits: read-only; 150 of 237 lines of the bare-name search were read.

## Defect found by the combined gate 2026-12-22

tools/perf_tour.gd extends tools/long_frames_probe.gd and still called pipelines(), which this branch moved to tools/lib/probe_route.gd. The author and the review both missed the inheritance. The coordinator repaired it in prep/nobake3-1222. Checked at 7e948ada1c: no other script inherits from a changed probe, and no bare call of a moved function is left in tools/ or tests/.

## Handover to the laptop 2026-12-22

State: landed on main in the coordinator's prep/nobake2 package (merge 272fc9d9d8), present in origin/main 4d94045b67. Worktree mume3d-toolsweep removed; nothing uncommitted. The local branch on arch and origin/tools/retire-unused-1222 still exist. To close: the ticket is needs-verification, stage live, and asks for an independent review record and a named check. The review was done by a fresh reviewer (sections above) but not recorded with tools/ticket_review.py. Named checks: tests/test_model_census.py and tests/test_room_key_stable.py. Do not claim a Godot result without reading the package's gate record; the author ran no Godot test. Only the laptop can answer: were the kept tools used there? The usage count read arch's sessions alone. Look for igpu_rerun.sh, hud_probe.gd and pipeline_cache_check.py in the laptop's own session logs; retire what neither machine uses. Optional next cut, only if the user wants it and as its own ticket: merge tools that do similar jobs (side censuses, entrance censuses, performance probes). Before moving a function out of a GDScript tool, search for scripts that extend it: perf_tour.gd broke that way. Restore anything retired: git show 5201395f17:PATH fails for deleted files; use git show 9bb3d5e71c:PATH.

## Laptop use of the three uncertain tools 2026-12-22

Searched this laptop's 4,066 Claude session logs (2026-09-04 to 2026-12-22) for commands that run the tools, not mentions. All three were used here, so all three stay; no new branch. - `tools/igpu_rerun.sh`: run at least ten times from 2026-09-30 to 2026-10-02 (rounds 2 to 4, the floor shader bisect and more). It is the only tool that compares commits on the Intel GPU; its ticket P.8 is superseded. - `tools/hud_probe.gd`: run on 2026-09-30 by `tools/igpu_rerun.sh` (output: stand 51.1 ms balanced, 43.9 ms performance). That script still starts it with `--hud`. - `tools/pipeline_cache_check.py`: run on 2026-10-29 on the kept cache folders and in the L6 cold and warm starts (all whole). `tests/test_pipeline_cache_check.py` covers it and the open FEAT.154 names it. No run of any of them was found after those dates. Gate record: package nobake1222i landed 4d94045b67. Its landing gate ran on c2163dabdb (4d94045b67 adds only the CHANGELOG entry) and passed: 23 of 23 Godot tests, 68 Python modules, with test_model_census.py (11 tests OK) and test_room_key_stable.py (13 tests OK). The review of 66f3e8e729 cannot be recorded for closing: 5201395f17 (a .uid file) landed after it. A fresh review of 4d94045b67 is under way.

## Independent review 2026-12-22 · 4d94045b67 · fresh indemma-reviewer agent a7e034ce28f1ebe59

- reviewer: fresh indemma-reviewer agent a7e034ce28f1ebe59
- model: opus
- day: 2026-12-22
- sha: 4d94045b67
- verdict: hold
- check: test_model_census.py, test_room_key_stable.py, scripts_compile_smoke
- remaining: delete tools/model_usage_merge.py and its ruff_baseline row; run the release tests, test_door_fit, test_project_audit and long_frames_smoke once
- source: side-session note FEAT.718-review-2026-12-22.md
- holders: fresh indemma-reviewer agent a7e034ce28f1ebe59
- recorded_by: 72ac41ca-b99c-4a1e-ab1d-e227e0e85303

## Repair and gate 2026-12-22

Second review round (same reviewer): LAND for fix/718-usage-merge-1222 @ 9c78b588ca, which deletes the leftover tools/model_usage_merge.py. The four release tests, test_door_fit, test_model_census and test_project_audit are green on it on the test machine. long_frames_smoke is red on it and equally red on 9bb3d5e71c, the commit before this ticket's work, so this ticket did not cause it: FIX.1498. The landing gate counts as failed because that smoke was added to it by hand; the 14 Python modules passed. Next: after bake1300 has landed, the plain landing gate on 9c78b588ca, record the review, PLEASE LAND.

## Independent review 2026-12-22 · 9c78b588cac5 · fresh indemma-reviewer agent a7e034ce28f1ebe59

- reviewer: fresh indemma-reviewer agent a7e034ce28f1ebe59
- model: opus
- day: 2026-12-22
- sha: 9c78b588cac5
- verdict: land
- check: test_model_census.py, test_room_key_stable.py, scripts_compile_smoke
- source: FEAT.718-review-2026-12-22.md, rounds 1 to 3, in the shared notes folder
- held_by: fresh indemma-reviewer agent a7e034ce28f1ebe59
- answers: Same reviewer, round 3: the second copy is deleted, the release, door fit, census and audit tests are green; long_frames_smoke is red before FEAT.718 too and no longer blocks (FIX.1498). Condition: the package holding this SHA has a green landing gate.
- recorded_by: 72ac41ca-b99c-4a1e-ab1d-e227e0e85303

## Note 2026-12-22

Paused 2026-12-22 about 17:25 on the user's word, relayed by the session Wrapping up, which watches the board and wakes this session for a fault. State: fix/718-usage-merge-1222@9c78b588ca is with the coordinator for package h (no bake, after bake1300; message 06b5f52bdf2f), review LAND recorded, on condition of a green package gate. After the pause: check that the ticket closes, remove the worktrees mume3d-fix718 and mume3d-fix718-base on the test machine, delete tools/retire-unused-1222 (all its commits are on main).
