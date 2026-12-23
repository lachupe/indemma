---
id: "FIX.1225"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The log has no \"could not be read twice\" line for the two files and the town hall kit piece draws its model, not the stand-in shape", "scenario": "A town room whose kit uses EA03_Town_Building_Administrative _01a draws the model"}
fast_check: "Test that every release-set model path resolves to a readable file through the game's own function, spaces included"
deep_check: "A start with the study probe and a picture of a town hall room"
topic_plan: "docs/plan/loading-track.md"
landed: "159e9180a9b4 2026-12-20"
implementers: ["60a59fa4-9e14-4e7b-9232-08bcdf18b42f"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_import_cache.py"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "159e9180a9b4 2026-12-20", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1225 — Two model files with a space in the name never load; their stand-in stays
## Goal and scope

Request: the user, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?" and the standing goal "I want everything to be loaded before we actually let player in"; then, on the study's list: "File all as tickets, go one by one, though start with the minimap!" (the minimap ticket is filed separately; this ticket is the next one on the list, one by one). Plan and earlier words: [the loading plan](../../../plan/loading-track.md). Study: indemma-knowledge `studies/loading-1216/runtime-built.md` (raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour: halls from room 1, relocation to Bree 117089, relocation to forest 6321; Full preset, Forward+, test machine under a running bake, so main-thread times are a loaded desktop's and the laptop is 2-3 times slower).
Outcome: Two model files with a space in the name never load, in every run of the study and of the full-detail study ("could not be read twice; its record's stand-in shape stays"): `assets/emaceart/models/EA03_Town_Building_Administrative _01a.fbx` and `EAN_Town_Building_Administrative _Na.fbx`. Find why (path handling of a space in KitLoad or ModelPreload, the release set `data/release/emaceart.txt` line `models/EA03_Town_Building_Administrative _01a.fbx`, or the import) and fix the cause so both load and draw; the stand-in (`data/render/model_stand_ins.json`) stays only for files that really cannot be read. If the space is the cause, the one place that turns a record's path into a file path handles it for every model, not these two.
Depends on: None. Related: PERF.127 and FIX.1196 (the model reads).
Constraints: ADR 0404 (preloaded models; a stand-in only for files outside the cache or live edits). Do not rename the files to hide the symptom unless the cause is the import, and then rename in one place with the release set and `town_kit.gd` (`"hall": {"file": "EA03_Town_Building_Administrative _01a"...}`) following. No comments in code; no quick fix.

Fact and owner: model path to file resolution: KitLoad / ModelPreload and `data/render/model_stand_ins.json`; the town kit table `src/runtime/rooms/town_kit.gd` names the file. Name the one owner of the path form in the fix.

## Acceptance

- Both files load in the Loading step (`MODELS_LATE` 0, no `after_ready` read for them) and their models draw in the rooms that use them (the town hall piece of `town_kit.gd`); the log has no "could not be read twice" line for them.
- No other model in the release set with a space (or any other unusual character) in its name is read differently from the rest: the fix names how many such files exist and shows each loads.
- Pictures of a town room that uses the hall piece show the model instead of the stand-in shape.
- Failure case to show: a cold start: the two names are in the Loading step's list and none is "read twice" or stays a stand-in.

## Validation

- Fast: a smoke or Python test that every model path in the release set resolves to a readable file through the same function the game uses, including names with a space (counts, not a listing of today's names).
- Deep: a start with the study's probe; a picture of a town hall room.

## Decisions and evidence

- Study side finding: "A model file with a space in its name never loads ... in every run of this study and of the full-detail study. The stand-in stays in play." Cause not looked into: path handling or the release set/import.
- Priority P2: a bug in a few rooms (two files, town hall pieces), not breaking play (indemma-prioritize rule 3).
- The files are not in this checkout's assets (store); check on a machine with the store pulled.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/runtime-built-1217)
Implemented: nothing yet
Validation: none
Next action: reproduce on the test machine, read the first failing load in the log
Blockers / unverified: cause unknown; the files live in the store

## Worked 2026-12-19 (worker fix-1225-1237-1230-models)

Branch claude/fix-1225-1237-1230-models-a21b41 (commit 159e9180a9, tip a8c16f84f8 with FIX.1230).
Cause: not the game. The study ran in a worktree (mume3d-detailnow) whose import cache lacked
`EA03_Town_Building_Administrative _01a.fbx-<md5>.scn` ("Cannot open file res://.godot/imported/..."; arch's main checkout has it).
tools/import_cache.py NAME_RE stopped a name at whitespace, so `fill` (tools/worktree_setup.sh) never linked the file into a new
worktree and `prune` would have deleted it as stale. Reproduced on the laptop: main had the .scn, this worktree lacked it.
Owner of the path form: tools/import_cache.py imported_names(), now also used by missing_imports and tools/stale_imports.py.
After the fix a fresh worktree on arch and on the laptop gets the .scn and .md5 (2 of 2).
Count: the tree holds one source with a space in its name (this one). `EAN_Town_Building_Administrative _Na.fbx` exists nowhere
(no log, data or asset on either machine).
Validation: tests/test_import_cache.py SpacesInNames (incl. every spaced .import of the tree), tests/test_stale_imports.py;
quick_gate plain PASSED on arch.
Unverified: no cold start with the study probe nor a town hall picture (deep check) was run; the game's KitLoad path is unchanged.
Hand-over 2026-12-19: PLEASE LAND claude/fix-1225-1237-1230-models-a21b41 @ 09e3a9bf71 (board fa5bd7d08cf8), plain quick_gate PASSED
on arch after merging origin/main, handover_check ok. Stage not set: `task_index.py stage FIX.1225 package` is refused because
tools/verification_routes.py resolves docs/plan (a link into .records) and then finds it outside docs/.

## Independent review

Reviewer: Coordinator 7263952b01b1, 2026-12-19. Judged SHA: 09e3a9bf71. It contains the landed commit 159e9180a9. Verdict: PASSED, for the ownership rule of ADR 0212 only. Original: status board, message b3028610daa0, from Coordinator 7263952b01b1.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_import_cache.py
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
