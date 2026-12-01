# Optimization plan: context, docs, modularity (2026-10-21)

Status: mostly DONE (2026-10-24, the coordinator). The current state is the table below; "Status at parking" further down
is the 2026-10-21 snapshot, kept as history, and the rows keep their briefs.

## Current status (2026-10-24)

| State | Packages |
|---|---|
| Done | D1-D6, H1, S1, S1b, N1, P1, B0-B7 (B7 release script; release bake 1315 -> 731 s, FEAT.107), T1-T6, R0-R9 (R8 folded into FEAT.83, done), agent efficiency G/A/B/F/H and C/D/E (FEAT.94), remote gates, the verifier repaired (store pull + import in its worktree) |
| Being done (2026-10-24) | K1/K2 as a commands manual with examples (the user: "most useful would be commands manual and examples"); S2 storage inventory (no deletes without the user); FEAT.85's measurement items; FEAT.88's last forwarders and primitive builders |
| Waiting on the user | D7 map-knowledge layout (proposal below) |
| Dropped | B8 tools/ layout (low value, churn in every citation) |
| Manual only, when the user decides | M1, M1a map analysis |
| Verifier | nightly (systemd user timer, installed by the user) and by hand: `tools/verifier.sh --once` |

Sources: `optimize.md` (the user's untracked notes, deleted 2026-10-21; its open points are FEAT.85) and four read-only analyses
made today (docs, bake, runtime, native/tests/kits). Their key facts are
below, so workers don't need to rediscover them.

## Status at parking (2026-10-21, main 9c899252f)

Done and landed: D1 (archive ~/mume/archive, tag docs-archive-2026-10-21), D2, D3, D4, D6 (15 docs in docs/current,
tag docs-archive-d6, stale-citation check; 44913c4b3), S1 (packs in indemma-store, maps read in place; Pandora map
deduplicated), S1b (worktree readiness), N1 (via S1: native libs cached by source), B0 (bake baseline), B1, B2-B4
(world_bake 8,725 -> 1,101 lines, byte-identical), T1, T2, T6 (machine.conf: slots, nice, scratch; 3de96dcdf).
Side results: the rules' hash ignores comments (56cad0a13); FIX.249 max_stretch 2; FIX.250 stale code text.

Open, in the planned order (pick up from here):
1. D5 agent entry points (AGENTS.md 60-75 lines, compact task list, short TODO; optimize.md -> a FEAT task).
2. P1 no absolute paths; B7b bake scratch; Python tempfile use through store_paths.scratch().
3. K1 map-edit kit, then M (measure one map edit before/after), K2 other kits. FEAT.76 depends on K1 and on the
   space model (FEAT.83); see FEAT.76's build order.
4. T3-T5 tiers, shared fixtures, coverage lookup.
5. B5 surface_bake split, B6 planes_faces, B7 release script + perf, B8 tools/ layout.
6. Runtime (Phase R; ten packages, two at a time, owned files disjoint):
   - R0 rename map_playground.gd -> src/runtime/app/map_explorer.gd (first; touches citations everywhere).
   - R1 data loading: core/json_file.gd (40 copied JSON loads), map/bake_folder.gd (heights.json parsed in 4 places).
   - R2 MapRoomView split (faces, cliffs, town, ground frame); R3 MapWindow split (reach preload, resting pool, local
     spaces, roofs, wall fade); R4 RoomBands split + a typed RoomBuild context for 54 reach-ins.
   - R5 MapProps / ObjectView splits; R6 InstanceSurround inner classes out.
   - R7 connectivity: session/package_router.gd for the 38 files that subscribe to the link directly.
   - R8 editor forwarders (81 in geometry_ops.gd): fold into FEAT.83's rebuild instead, which rewrites that code.
   - R9 quick wins: 24 dead functions, primitive builders -> ShapeLibrary.
   - Wave 2 (settings keys in map-loader.json from ~12 files, the 13 unregistered MUME* env vars, explorer.* reach-backs)
     after wave 1; its briefs get written then.
7. M1 map-analysis inputs + check-inputs + kit page (gap 1 closed: Pandora is in the store); M1a waits on the
   ThinkPad (done 2026-10-22; its task file was deleted 2026-10-30, git history).
8. D7 map knowledge layout (awaits the user), S2 storage/ inventory (delete nothing without the user).
9. H1 history rewrite under a freeze (remove .claude/worktrees first), then TP the ThinkPad migration guide (last).

Pending at parking: the next world bake (FIX.249's three miniatures; the user's go) then a second found refresh
(FIX.217 order); the nightly quick-world rebuild once (bake comments changed its stamp).

## Rules for every package

- One worker per package, its own branch/worktree, claimed files only.
  At most 2 workers at a time on the critical path (plus 1 docs-only).
- Behaviour-preserving moves first; algorithm changes are separate tasks.
- Coordinator lands every package (`land.sh --gate`); workers hand off
  branch, SHA, gate line.
- Tests at nice 19; heavy bakes on the desktop; bakes go into scratch,
  never `data/world`.
- Briefs name files, line ranges, commands and a turn budget. Sonnet for
  mechanical packages, Opus for splits with judgement.

## Corrections to earlier estimates

- docs/ holds about 350 images, not 2,400: 178 tracked (74 MB) plus
  169 untracked (about 100 MB) in `review-2026-09-30/*-pics`.
- `.git` is 4.4 GB; moving files out does not shrink it. The win is in
  search and context. No history rewrite.
- Bake time is about 154 s plus a 330-367 s planes stage. The docs say
  35 s, which is out of date.

## Phase D: docs (start first, lowest risk)

Before the first `git rm`, tag `docs-archive-2026-10-21` and push it, so
every moved path stays reachable on GitHub.

| ID | Package | Model | Notes |
|---|---|---|---|
| D1 | Archive outside repo | Sonnet | Copy with checksums to `~/mume/archive/indemma-docs/<topic>/`: untracked review pics (102 MB, no git copy), captures/ (40 MB), handover-2026-10-0*/, room-survey/, research/, readings-analysis/, wip/ (32 unreferenced images), relief PNGs, tier-B docs (14 md + 6 html: HUD proposals, powwow, player-character, survey-standalone-rooms ...), uncited task workspaces. Write `archive/README.md`: purpose, snapshot SHA/tag, a table per topic (original path, dates, content, value, superseded by), restore commands, sha256 manifest. |
| D2 | Data out of docs | Sonnet | Do each tool with its tests in a single commit. item-generation/records (1,462 json) → `data/items/artwork-records/` + `.gdignore`, regenerate artwork-plan.json; `docs/data/*.tsv` → `data/combat/`; place-readings APPLY tsv, cloud-room-heights ceilings.json, cloud-moria-ways (.py → `tools/readings_cloud/`); 7 `*-prompts.json` → `data/props/prompts/` (9 citations). Full path list: Appendix A. |
| D3 | History tier A + search scope | Sonnet | 33 cited-but-historical docs → `docs/history/design/` with one sed per file over src/tools/tests/data; 4 root Sept files → `docs/history/root-2026-09-30/`; root `.ignore` hiding `docs/history/` and non-active task workspaces; `docs/README.md` (30-line map); `docs/history/INDEX.md`; local-link check in `project_audit.py`; fix the 3 broken links in contracts/README. Keep in place: `history/todo-before-2026-10-12.md` (489 task hashes and a test depend on it), architecture-plan.md (70 citations; add a status line). |
| D4 | CHANGELOG and README | Sonnet | Changelog: move the whole text to `docs/history/changelog-2026-10-12-to-2026-10-21.md`; the root keeps `## date — title (IDs; sha)` + ≤2 lines, rolled by a new `tools/changelog_roll.py` to 300 lines or 7 days, whichever is shorter. Keep the `## ` format that land.sh/changelog_merge.py parse. README: keep lines 1-64 plus the repo map (≤250 lines), and move the rest to `docs/guide/{play,authoring,development}.md`. |
| D5 | Agent entry points | coordinator | After D1-D4: AGENTS.md to 60-75 lines (optimize.md §4), CLAUDE.md wrapper, project-index; `task_index.py list` compact when unfiltered; shorter generated TODO. Turn optimize.md into a FEAT task. |

| D6 | Compaction (the user, 2026-10-21) | Opus, one per subsystem | Archive all ~89 dated design/history docs at the docs root (the 56 still cited and the 33 tier-A docs). Replace them with about 10 current-state docs written from the code: bake pipeline, ground/heights, room rendering, props/placement, water, HUD/UI, session/protocol, editor/overlays, data loading/caching, assets/models, testing. Each states what is true now, with a file map, and links to the tag for history. Rewrite the ~600 code comments that cite old docs to point at the new doc or contract. |
| H1 | History rewrite (DONE 2026-10-22, 4f4150ebb) | coordinator | During a freeze (all branches landed or dropped, worktrees removed): first write a mirror bundle to the archive. Then `git filter-repo` removes blobs that are not in HEAD (old item pictures, UI PNGs, baked .bin, doc pictures) and keeps every commit and message. Use filter-repo's commit-map to rewrite SHAs cited in the tree. Force-push, and reclone on the ThinkPad. Approved 2026-10-21. Runs after D1-D4 and S1, so the moved-out files are purged too. |
| S1 | Into indemma-store (approved 2026-10-21) | Opus | Through the existing `store.sh`/`store.json` mechanism: baked `data/world` outputs (re-committed on every bake, 541 MB of history), `assets/items/generated` (153 MB, read at runtime), `data/imports/mumedb` (49 MB), and the model and texture assets. Organised as packs (the user, 2026-10-21): one folder moves and restores as a unit with everything in it (images, models, json, README). `assets/items` is one pack, including the item records, drafts and references moved in from docs. `.import`/`.uid` files go into the pack unless a scene refers to those assets by uid. Native `.so` files leave git and are built on each machine (cached by source hash; the GDScript fallback covers a machine without a toolchain). Must land before H1. |
| D7 | Map knowledge layout (proposed, awaiting the user) | Opus | Three tiers. (1) Curated map knowledge that the bake or game reads stays in git under one root with a README: per-area readings, terrain facts, relief, pandora match, the readings_* overlays, found, spaces and the hand layers. (2) Expensive-to-redo analysis outputs become a "map-analysis" pack in indemma-store: cloud/LLM reading runs, MumeDB scrapes, proposals, measure tables. (3) Reproducible scratch stays in storage/. Conclusions go into D6's current-state docs. |
| M1 | Redo the map analysis | Opus | Audit 2026-10-21. Deterministic steps can be redone from git + store; the gaps are: (1) the Pandora mume.xml (sha1 8ce36dc8) is only in `~/data/History/*.7z`, handover-files and /tmp, so it goes into the store's `maps/` with `store_paths.py pandora`; (2) raw room-reading runs and proofreading `final/` (classes, joined, rules, zone-all, today.json) are only on ~ (the ThinkPad?) and become a `readings-runs` pack; (3) every prompt version (rr-2..rr-6, sd-1/2, pr-1, the relief rubric, the cloud prompts) is extracted from history into `data/world/readings/prompts/`; (4) Scope (the user, 2026-10-21): be able to redo it consistently when needed, not rerun it now. So M1 is: the inputs secured ((1)-(3)), `map_analysis.py check-inputs`, and one kit page `docs/kits/map-analysis.md` with each step's command, per room and per area. The room/area runner waits until a rerun is actually needed. |
| P1 | No absolute paths (the user, 2026-10-21) | Sonnet | After S1. Clear `tests/store_paths_allowlist.json` (24 tools files) and replace it with a zero rule. Extend the check to src/, tests/ (e.g. ground_height_smoke's ~), run.sh/tools/*.sh, data/**/*.json and scenes. Every location comes from map.conf / `tools/store_paths.py` / res:// / the git common dir. Add a line to AGENTS.md. |
| M1a | ThinkPad readings runs | ThinkPad session (task file deleted 2026-10-30, git history) | After S1. ~/mume/storage/readings/ (raw room-reading runs, proofreading final/, proposals/today.json) goes into the store as the `readings-runs` pack with `store.sh push`. |
| TP | ThinkPad migration guide (the user, 2026-10-21) | coordinator | Last step, after H1: one `docs/tasks/thinkpad-migration/TASK.md` with a fresh clone after the history rewrite; `store.sh pull`; native libs; worktree setup; no absolute paths; pushing ThinkPad-only material into the store (readings runs from M1a; pack sources from `indemma-library-2026-09-29.tar.zst`, an 880 MB ThinkPad export, which has to be unpacked into files under the 95 MB limit and sorted into packs or sources/, with the duplicates dropped); and the per-machine settings: write the ThinkPad's own untracked `<git common dir>/machine.conf` (its GODOT_SLOTS, NICE, STAGGER, SCRATCH on its disk rather than tmpfs, BAKE_WORKERS; check with `tools/machine.sh --show`, see docs/setup.md "Machine settings"; the old `godot-slots/limit` and `stagger` files are still read as defaults until then); and a check list. |
| B7b | Bake scratch | Sonnet | Each bake leaves a 133 MB `planes-faces-*`, a 25 MB `planes_faces_*` and `bake-shifts*` in /tmp and never removes them. On 2026-10-21 that filled /tmp to 76% and made gate logs vanish. The stage must clean up after itself, and scratch goes under `${TMPDIR}` or the storage folder. |
| S2 | storage/ inventory | Sonnet | storage/ is 58 GB (height-field 44 GB, godot source 6.9 GB, full-size pictures 2.8 GB …). Classify each entry as keep, move to a store pack, or delete, with a README. Delete nothing without the user. |
| S1b | Worktree readiness (found 2026-10-21) | Sonnet | `tools/worktree_setup.sh` copies main's `.godot` only when the worktree has none. An agent's first Godot run creates a nearly empty cache (1,112 of 32,368 imported files), so smokes fail with thousands of "Cannot open .godot/imported" errors. Packs are also missing unless `store.sh pull --local` ran. Fix: setup fills missing imported files (`cp -an`) and pulls packs every time; `quick_gate.sh` and `land.sh` check both up front and refuse with a clear message instead of failing tests. |
| R0 | Rename | Sonnet | `src/world/map_playground.gd` → `src/runtime/app/map_explorer.gd` (the class has been MapExplorer for a while); update world.tscn, uid, layers file and citations. |

Result: the default search covers about 790 md files (702 of them task
records) instead of 1,142. The root markdown drops from about 103K tokens
to about 15K.

## Phase T: tests, gate output, kits

| ID | Package | Model | Notes |
|---|---|---|---|
| T1 | Gate failure detail | Sonnet | `quick_gate.sh`: for each failed, LEAK or TIMEOUT line, print up to 8 `ERROR/SCRIPT ERROR/test_support: FAIL/at:` lines from its log; explain `errors=N` on passes. |
| T2 | Quiet runs | Sonnet | `run.sh --quiet`/`run_all.sh`: full log to a file; print the verdict, `FAILED CHECK: msg` lines (new print in `test_support.check`), SKIPs and the log path. |
| T3 | Tier enforcement | Sonnet | A fast check that every smoke has a `tests/tiers.txt` line, with an allowlist of today's 122 unlisted smokes that may only shrink; then classify them using test-durations and test-deps. |
| T4 | Shared fixtures | Sonnet | `check`, `check_eq`, `settle`, `load_real_map`, `made_up_map` in test_support.gd; remove the 354 `check` copies, 115 `settle` copies and about 80 map-load blocks over several landings; lint new copies. |
| T5 | Coverage lookup | Sonnet | `pick_tests.py --covers=src/x.gd`; generated `docs/tests-index.md`; `test_cache.py --slowest=20`. |
| K1 | Map-edit kit | done as docs/manual (no wrapper tools, the user, 2026-10-24) | `docs/manual/map-edits.md`: the commands and worked examples; `tools/mapedit.py` is not wanted. |
| K2 | Other kits | done as docs/manual (no wrapper tools, the user, 2026-10-24) | `docs/manual/{found-and-bake,tests-and-gates,landing,store-and-machine}.md`; `tools/handoff.py` and `found_refresh.sh --after-bake --report` are not wanted. |
| M | Measure | coordinator | One comparable map edit before K1 and one after: turns, files read, bytes, wall time. |

## Phase B: bake pipeline (Python)

| ID | Package | Model | Notes |
|---|---|---|---|
| B0 | Baseline harness | Opus | `bake/compare.py` (sha of every .bin; JSON normalised without timings/paths) + `baseline.sh` (frozen Godot inputs; fast tier about 3 min, quick surface, 1 story pass, planes stage off; full tier about 10 min). Run the baseline twice to prove determinism (PYTHONHASHSEED=0, fixed workers, same Pillow). |
| B1 | Shared core | Opus | `bake/` package: common, mapxml, noise, grid (FINE, conversions), fineio read side. world_bake and surface_bake re-export. Fix the quick-bake stamp to hash `bake/**`. |
| B2-B4 | world_bake split | Opus, one agent, serial | Leaves (shapefile, warp, arda, spaces, verify, selfcheck), then heights (room_heights, knowledge, readings, relief_land, area_solve), then fine/settle/hand/story + `main` → stage functions over `BakeContext`. world_bake.py ≤1,200 lines, all `world_bake.X` imports used by tests kept. Module map: Appendix B. |
| B5 | surface_bake split | Opus | After B1; keep the fork context `_C` in one `ctx` module, referenced as `ctx._C`; verify with workers=1 and N. |
| B6 | planes_faces | Opus | Break `run_region` (1,303 lines) into steps; check by rerunning the stage on a copied world dir. |
| B7 | Release script + perf (DONE 2026-10-22, B7.md) | Sonnet → Opus | `bake/release.sh` (the recipe exists only in task notes today). Then in-process story passes and an Arda/warp cache (saves ≥15-20 s per bake), exact numpy `window_extreme`. |
| B8 | tools/ layout | Sonnet | `tools/{bake,dev,readings,probes,studies,assets,archive}`; entry-point stubs stay; .gd moves with .uid and `res://` refs. pandora_grow and the readings_dryrun_* files go to studies/archive. Last, after B4-B6. |

## Phase R: Godot runtime

Facts: no autoloads. `map_explorer.gd` (MapExplorer) is the wiring
root; 15 controllers reach back through `explorer.*` about 900 times.
There are 129 "one round" forwarders (81 in geometry_ops.gd), 40 copies
of the JSON-loading line, heights.json parsed in 4 places, about 25
settings keys in map-loader.json written from about 12 files, 13
unregistered `MUME*` env vars, and 38 files subscribing to the link
directly. Seams and line ranges: Appendix C.

Wave 1 (owned files disjoint; run 2 at a time):

| ID | Package | Model |
|---|---|---|
| R1 | Data loading: `core/json_file.gd` (read + mtime cache), `map/bake_folder.gd` (one resolver for env overrides, single owner of heights.json/world.json) | Opus |
| R2 | MapRoomView split: faces, cliffs (`build_cliff` 544 lines moved as-is), town, ground frame; keep `build_map_room` | Opus |
| R3 | MapWindow split: reach preload, resting pool, local spaces, roofs/ceilings, wall fade | Opus |
| R4 | RoomBands split + replace 54 `view._catalogue` reach-ins with a typed `RoomBuild` context | Opus |
| R5 | MapProps and ObjectView splits (wall art, slots, bridges, variety, dwellings) | Opus |
| R6 | InstanceSurround: move `Field`/`Faces` inner classes out, then the sea/cover/mesh builders | Sonnet |
| R7 | Connectivity: `session/package_router.gd`, migrate session subscribers | Opus |
| R8 | Editor forwarders: repoint 81 geometry_ops forwarders, type `var app` | Sonnet |
| R9 | Quick wins: 24 dead functions, primitive builders → ShapeLibrary | Sonnet |

Wave 2 (serial, after wave 1): R10 HUD off the raw link onto session
state, split group_frames/hud; R11 `profile/client_settings.gd` +
`core/env_flags.gd`; R12 remaining forwarders (MapRoomView, local space
root, world_terrain, entity_view); R13 MapExplorer delegates → typed
contexts for controllers.

Golden-output risk: move functions verbatim and keep the order of RNG
draws and node creation; `props_golden` and the golden captures must
stay equal. Every new file needs a line in `architecture_layers.txt`;
allowances may only fall.

## Phase N: native

- No Rust rewrite. It would mean a second port of about 3.4k lines and
  re-proving that it matches GDScript bit for bit. gdext on the web is
  experimental. The real cost is the twin GDScript/C++ band code, and a
  rewrite doesn't change that.
- N1 (Sonnet, when native next changes): stop committing `.so` files
  (build in the verifier, or store them); record a source hash in the
  library and check it in `native_fallback_smoke`.
- N2 (later, Opus): if more speed is needed, the per-room plan worker
  (8-15 ms a room, single lane) is the next native kernel, not the bake.

## Order and staffing

1. Start gate: fix/full-run landed.
2. D1 + T1 in parallel (docs/tooling, no shared files), then D2, D3, D4,
   D5 one after another, alongside T2-T5. K1 once T1/T2 are in; measure M.
3. B0 can start alongside phase D (new files only). B1-B4 is one Opus
   worker in sequence; B5/B6 run alongside B2-B4.
4. R wave 1 once B is under way: R1 + R8 first (small), then R2-R7
   two at a time. Wave 2 after.
5. N1 whenever native code next changes.

Coordinator (this session): writes the briefs, checks each result
against this plan, lands, keeps this file's status column up to date.

## Appendix A: paths that read into docs/ (D2)

tools: item_artwork.py:21,160,161,237; item_defaults.py:14,41;
capture_review.py:257,264,267; readings_dryrun_common.py:21,24;
readings_landmarks.py:31; heights_measure.py:40,41,412-413;
readings_stats.py:293; readings_ways.py:69,693; readings_ceilings.py:25,63;
place_readings_apply.py:106,507,529,631,689; project_audit.py:67-68;
claim.sh:38; avatar_preview.gd:41.
tests: test_item_artwork.py:151,184; test_capture_review.py:215 (literal
string); test_readings_landmarks.py:38; test_place_readings_apply.py:15,139;
test_cloud_moria_ways.py:17, test_cloud_place_parts.py:9,
test_room_heights.py:13 (sys.path into docs); guild_keeper_drawn_smoke.gd:34
(a live-test log).
data: artwork-plan.json (1,827 paths), data/things/item/*.json (9),
data/ui/capture_wishlist.json (about 100 doc citations).
Keep in place: relief/*/rounds.json (relief_show), map-model.md
(make_release.sh), generated special-places*.md and model-coverage*.md.

## Appendix B: world_bake.py module map (B1-B4)

common 77-124 + 6502 + 6977-6998; shapefile 125-184; warp 185-601;
arda 602-739, 6370-6440, 6878-6976; room_heights 740-1550 + 3730-3772;
spaces 1551-1707; grid 1708-1768, 4175-4259, 4779; fine 1790-2209,
2329-2439; surface_io 2210-2328; settle 2440-2876; verify 2877-3069;
selfcheck 3070-3729; knowledge 3773-4092; relief_land 4093-4812;
readings 4813-5096; area_solve 5097-6367; hand 6441-6876; story
6999-7911; main 7912-8725. Duplicates to fold in: value_noise
(world_bake:1745 = surface_bake:86), smoothstep ×4, FINE=8 ×4,
read_json ×7, map XML readers ×8. Dead: planes_faces.style_field,
room_reading.given_hashes. Don't unify the zstd writers in a
behaviour-preserving package (the bytes change).

## Appendix C: runtime seams (R2-R6)

MapRoomView: side facts 12-307; faces 1096-2010; corners+cliff
2010-3070 (build_cliff 2310-2854); rib/materials/cave 3070-3544; town
3544-3732; ground frame 3743-4130; forwarders 4329-4351 (R12).
MapWindow: reach preload 97-200 + 1048-1365; budget 1386-1464; resting
1862-2111; frame show/hide 2111-2320; discovery 2320-2432; local spaces
2432-2840; ownership 3325-3623; roofs 3444-3461, 3623-3904, 4249-end;
wall fade 3964-4249; facade 325-965.
RoomBands: borders 44-882; band/line geometry 882-1854; kits 1854-2024;
thicket/rocks/steep 2024-2834.
MapProps: wall art 703-1348; slots 1440-2350; looks 2374-2500,
2695-2855. ObjectView: bridges 801-1545; variety 1545-2500; huts
2502-2682. InstanceSurround: Field 1779-2524, Faces 2525-2564.
Line numbers are from d103e8df9; recheck them after the test-fix landing.
