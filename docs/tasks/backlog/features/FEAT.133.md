---
id: "FEAT.133"
kind: "feature"
status: "done"
priority: "P1"
area: "review/bake"
legacy_id: "FEAT.133"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.133 — Review 2026-10-28, bake: 22 ticket drafts to split and run (BAKE.1-22)

## Status 2026-11-01 (mume-7f, from the reconcile of 2026-10-31 and the landings since)

| Draft | State | Left |
|---|---|---|
| BAKE.1, 2, 4, 11, 12, 15, 16, 21, 22 | done | — |
| BAKE.3, 6, 8, 9, 13, 14, 17, 18 | done | one small or cosmetic residue each, no ticket needed |
| BAKE.5 | done 2026-11-03 (wrap-up in release 2026-11-03aq 940de3412; before it: release 2026-11-02o2 b7f67fb7c: M1 one marsh rule, S3 steps 1-3 done (main 3e9aadca2: the bake alone decides closed sides, the client draws its letter), check (6) done (branch bake/bake5-check6: tests/test_side_record.py CheckSix, redefined as faces well formed plus the exits rule on the shipped letters; the C reasons are test_closed_sides, the client following the letter is cliff_side_agreement_smoke); R8 bed depth done (release p: R8 7610 to 126), P3 rim done (release q: surface.json `rim`), bank faults (release r: R1 286, R2 65) and the hand streams stepping down (release t) done, the water track shipped and its ratchets lowered, the country-image item closed by the user; reconcile done (branch bake/bake10-stamp-reconcile, no bake bytes: FACE_DROP is grid.STEP_MAX from bake.json and its readers equal it, tests/test_face_kinds.py OneOwnerEach; mountain.py AREA_OF is the one owner of the relief area and is not the client's country_image tint); branch bake/bake5-wrapup (user's calls 2026-11-03): door thresholds left out of R1/R2, far-under doors and the 8555 gorge are MAPEDIT.319-322, hand streams read the ground to BANK_REACH and drop in few falls, water_bake.step_rivers() (fires nowhere today; Misty Swamp already steps by its river profile), one R1 point rose 131 -> 132 on the trial (RV.1's last stretch beside 8437, a user decision); what remains: the user's calls of 2026-11-03 to carry out (doors at the waterline, BANK-CENSUS class b: a named exemption in the bank check for doors and openings whose floor sits at the water, as bridge decks are skipped; doors far below their water become Mapedit tickets, each reading the room text first since some MUME doors really are under water and lead to an air-bubble room, e.g. 3166 "Inside a Pond", a dive with a cavern east; lakes above lower land: option 2 of storage RIVER-DROP-DESIGN.md, a step only between two water rooms such as Misty Swamp 112393 down to 112224, lakes beside land rooms stay; the wrap-up worker takes the door exemption and the Misty Swamp step), the cliff-top streams RV.1 (out of lake 8487 past Broken Trail) and RV.5 (8555 Mountain Stream) (user 2026-11-03: they drop to the lower land naturally, top to bottom with falls or cascades, not hugging a cliff top; same rule as drop rivers, not raise banks; with the wrap-up worker; 8555 drawn as a pond with a hut in it goes to Mapedit), the Lhun sea-level hollow, FEAT.184 water depth per kind (its own ticket), and the reconcile of FACE_DROP / mountain.py AREA_OF from the design) | part 6 S1 done (bake/side_record.py, data/vocab/sides.json, HeightStory.side(), the three index tables gone); S2 done (branch bake/bake5-side-writer: side_record.set_letter is the one writer of a room's `sides`, used by planes_faces, water_verdict, massifs, word_cliffs; ratchet OneWriter in tests/test_side_record.py; fine.py named in the design no longer writes it; no bytes move); S3 decided and done; check (6) as drafted was false (691 C sides without family, 16617 faces on open sides: faces are cuts), now redefined; water: track on water/track (S1-S8 + the S6/S7 fix b79768407, rules R1-R10), ships in the next release batch with FIX.330; no-bytes slices done (branch bake/bake5-rim-marsh-checks): P1 ground_height and RoomGround use PlateRim.radius_toward (ratchet tests/test_rim_easing_owner.py), P2 tests/test_plate_rim_contract.py (blob, rects, clip hold; built plate expected-fail until P3), M0 marsh census (699 SHALLOW rooms: 365 both marsh, 9 bake only, 17 runtime only; tools/marsh_census.py deleted with M1, nothing left to compare); user's decisions 2026-11-02: M1 and M2 go ahead (one marsh rule), P3 approved and next, the "country" item closed as not one fact (relief mask vs shader rock tint); M1/M2 on branch bake/bake5-one-marsh-rule: the client's rule moved into bake/marsh.py marshiness() with one word list (words.MARSH_ROOM), heights.json `marshiness` per SHALLOW room, the old is_marsh_room and the client's MARSH_WORDS deleted, GroundEdges.marshiness() reads the baked value, ratchet at 0 in tests/test_marsh.py; S3 direction: the bake should own all reasons a side is closed (the word, overlay and sea-cliff reasons folded into the side letter) before the client fallbacks go, a census comes first; check (6) (side kind/face family) is to be redefined later; M1 trial after Mapedit's two review rounds: R8 7578 -> 7597 and R10 narrow 67 -> 69 accepted by the user 2026-11-02 (a bed-depth source fix is next; ratchet lowering waits for the data landing: apart 47 -> 41) |
| BAKE.7 | done | Godot starts: kept apart by design, not worth merging (steps 3, 6, 8 need each other's land; about 0.5 min at most, see the speed plan below); arrow_census stays (other tools read it) |
| BAKE.10 | done 2026-11-03 | E landed (e832eae92, surface 102 s -> 58 s, same bytes) and the stamp reconcile in release 2026-11-03aq; step 3 is the story-shift cache (a8f51d9bd). Speed plan below: A, B, C, D landed 2026-11-01; E in proof; G parked; F analysed (no gain, FEAT.182 for the output-changing order); C3 G1+G2 landed in release 2026-11-02o2 b7f67fb7c (godot reach stamps 338 scripts, probe reports a godot change); G3 done (main 7b638baa9), last item done (branch bake/bake10-stamp-reconcile): height_quick_world.sh's stamp holds the Python code keys and, for the Godot steps, the release manifest's recorded output sums (manifest.stamp_code(); reading the outputs would run Godot inside the stamp); P1 (branch bake/c3-p1-python-stages): the manifest's `code_stages` records the first stage that runs each module and stale.py restarts at the earliest stage of a changed module |
| BAKE.19 | done | the ledge steepness rule has one owner (4f8cf940f, now GroundLedges.ledge_whole() after the split 385c4ce98) |
| BAKE.20 | done | parts 1-3: rock.bin/corridors.bin out of the pack (df8f46d72, shipped in release 2026-11-01b); lake level 240 optional |
| FEAT.163 (incremental bake) | step 1 partly, step 2 for trials | manifest/verify out of the keys and kept trials landed (74f34d107); per-file stage tags (C3) left |

## Bake speed plan 2026-11-01 (mume-9b)

The design and its measurements: `storage/bake-speed-2026-11-01/PLAN.md` (a 16 min trial on a free machine: stage 1
608 s, of which about 83% runs on one core; stage 2 262 s). The user: "prioritize tickets that give us speed", then
"do all a, b and c together at once", then "schedule D, E, F etc steps after a, b, c".

Landed 2026-11-01 (measured in each proof bake; the next release measures them together):
- A, FIX.341 (2b1709847): stage 2 reads the surface back, its solve 112 s -> 7 s.
- B, the story-shift cache (a8f51d9bd): a hit skips both story passes, stage 1 492 s -> 361 s.
- C, kept trials (74f34d107): a manifest-only edit trial 930 s -> 127 s, a massifs edit kept trial 578 s. Trials keep by
  default in release-keep/trials (newest 2, up to about 24 GB); `--no-keep` for the old way.
- D, the mountain field in C++ with threads (00b87a006, bake/mountain_kernels.cpp): a build 72 s -> 17-19 s. The
  user chose C++ over Rust (the toolchain and godot-cpp are already here; the kernels can serve FEAT.150 too). The Python
  loops stay the reference and fallback (MUME_BAKE_NATIVE=off); a machine without a C++ compiler runs them.
- Code keys count C++ kernels like C ones (d45d96695).
- G, stage-2 tile reuse, parked 2026-11-02 (the user: "Park it"): branch bake/planes-stage2-reuse ef6fbe21d, design and
  logs in storage/bake-speed-2026-11-01/G-DESIGN.md and G-logs/. Proven byte-identical (check mode 26 of 26), but it
  saves only about 20 s a release (26 of 64 tiles replay: the 42 ledges reach 45 windows and the chain carries the
  change), costs about 3 s and 850 MB of scratch in stage 1, and would be a second replay system beside planes_keep.
  Worth taking up again after F shortens the tile chain, merged with planes_keep into one system.
- F, planes tile scheduling, analysed 2026-11-02 (storage/bake-speed-2026-11-01/F-DESIGN.md): no change. The 64 tiles form a
  chain 23 levels deep and at most 5 wide (each tile waits for its earlier king's-move neighbours), so the critical path
  (44.7 s of 110 s) is the bound and no reordering gains more than about 1 s. A real gain needs another tile order, which
  changes the land once: FEAT.182.
- The planes tiles' solve in C++ was profiled and dropped (storage/bake-speed-2026-11-01/PROFILE-planes.md): 22% is
  already LAPACK, 16% is small-call noise, the rest flat; G (stage-2 tile reuse) saves more.

Running then (one worker each, their proof bakes one at a time under `storage/bake-speed-2026-11-01/bake.lock`):
- A: the stage-2 surface resume misses on every release (`miniatures` comes back from the snapshot in another key
  order), so stage 2 solves the surface again: about 1.2 min every bake. Branch fix/surface-resume-key, a new FIX.
- B: a cache of the story passes' floor shifts, keyed on the inputs, knobs and the code the passes really run: about
  3.2 min when the edit cannot change the shifts. This replaces BAKE.10 step 3 as written ("the story passes in one
  process"), which is already true. Branch bake/story-shift-cache.
- C: manifest.py and verify.py out of every code key (C1), and trials that keep their state between runs (C2,
  FEAT.163): a manifest or verify edit about 3 min, a planes-only edit about 9-10 min. Branch bake/kept-trials.

Scheduled after A, B and C, in this order:
1. D: profile one bake, then the mountain field's hot loops (talus moves, gullies, unpit) in C, threaded over
   independent cells, with a parity test against the Python loop and no fast-math. 40-74 s a build today.
2. E: the surface band passes (borders, water, crags, blades, about 76 s on one core, in both stages) in C with
   threads, or in `pmap` where a pass is not a plain grid loop (BAKE.10 step 4).
3. F: planes tile scheduling: the critical chain started first, windows made earlier (at most 5 of 8-12 tiles run
   at once today): 0.5-1 min free, 2-3 min under load (BAKE.10 step 5).
4. C3: each code file tagged with the first stage that runs it, so a code edit starts the bake at that stage
   (Opus design first): 3.6-6.3 min an edit.
5. G: stage 2 replays the planes tiles whose inputs equal stage 1's (about 1 min; high risk, Opus design first).
6. The planes stage's global passes (word cliffs, join, room planes, about 80 s) in C: last, if at all (logic over
   rooms and ledges, hard to port).

Every step keeps the output byte-identical (bake/compare.py, 26 of 26 world files). Considered and not taken:
the GPU (its float order differs from the CPU's and between GPUs, so the land would change and stop being
reproducible across machines; worth it later for FEAT.150, the runtime land bake), stage 1 without its planes stage
(moves the ledges), merging the Godot starts (BAKE.7, about 0.5 min). The map tier's own speed is FEAT.181.

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: BAKE.1-3 are green-main tools. (planner, mume3d-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

The review day of 2026-10-28 (the user: "I want to run full code, architecture, rendering, tests, agentic coding
review"; "make sure you have all your findings either in one ticket for later separation and execution or already
split tickets"). This ticket holds every bake finding of that review for later separation: 22 drafts, each
a full ticket body (source to remove, places, fix as one API or one path, contract test, effort, the ticket it
extends) in `mume3d-knowledge/proposals/review-2026-10-28/bake/tickets.md`, ranked and argued in `report.md` beside
it (mume3d-knowledge commit 7fb3d35). Every draft was found by a slice reviewer and checked by a separate refuter on
main 1eba25d69; the report's section "What the refuters corrected" says where a draft was narrowed.

The drafts, in the report's order (draft names, not ids: a draft becomes a FIX or FEAT with a new id when split):

- BAKE.1 — A bake is one folder: every baked file from `BakeFolder.folder()`, one `heights.json` parse, the lint over every baked name
- BAKE.2 — One bake manifest: inputs, code, knobs and outputs declared once, and every stamp, key and gate derived from it
- BAKE.4 — A stamp-resume hit gives the same surface as a miss; the mountains' field as one cached step
- BAKE.3 — One `WorldFolder` reader-writer: every world file written once at the end, paint after planes, `bake.json` input only
- BAKE.5 — Ship verdicts, not rules: the bake computes each room fact once on the final land and the runtime reads it
- BAKE.7 — One recipe in code, one Godot input pass through a public `MapLayout` API, one Arda and beside resolver
- BAKE.8 — Hand layers and reading facts: one reader each, a hard exit on bad JSON, one id registry, the statements path from ctx
- BAKE.6 — Bake-side constants and vocabularies once: step limits from `bake.json`, `FINE` from `grid`, one terrain-class table, one word module, one of each grid helper
- BAKE.9 — Bake module edges, the bake half of ARCH.11: environment knobs through one recorded reader, an explicit `SurfaceContext`, bytes independent of `BAKE_WORKERS`
- BAKE.10 — FEAT.107 follow-up: the prototype mode out of the release tile, the measures off the chain, the story shifts in-process, the band loops in `pmap`, solve and wait seconds split
- BAKE.11 — One solver primitive and shared water rules for the first solve, the areas, the readings and the story
- BAKE.12 — `side_kinds.json`: a stage of the bake on the bake's own land, or land evidence out of the table; the table's sha recorded
- BAKE.13 — Tests guard rules: `selfcheck` as unittests, no shipped-state assertions, one tracked file list for both path scans, the dead parity leg deleted
- BAKE.14 — Store hygiene: `data/world` split into outputs and hand inputs, `exits.json` out, one `.before-pull` keeper with restore and prune, baseline scratch pruned
- BAKE.15 — Delete the runtime paths the bake made obsolete: `Source.COARSE`, the detail-noise branch, `noise.py`'s claim
- BAKE.17 — One freshness answer and one gated path: `bake/stale.py` over the manifest, `compare` keyed by inputs and fed by the verifier, `gate_auto` from the manifest, `release.sh --out` then `--promote`
- BAKE.18 — `store.json` records only what a push sent; `world.json` names its own pack and grid; prune by refs; packs carry an input stamp
- BAKE.16 — No bake input reads a bake output: found's land answers, the sea mask and the side kinds' land evidence become bake outputs; a contract test over `data/overlays` and `data/sides`
- BAKE.19 — The Godot half of the bake: `BakeAnswer` and `BakeLoad` in `src/map`, no `res://tests/` in a bake step, `found refresh` reuses its layout, one `display`, the ledge rule in the planner, P.9 decided
- BAKE.20 — Land codecs named once: structured raster specs in `world.json`, one `BakedFile`/`LandClasses` reader, generated shader constants, `ground.bin` out of the load, check-only outputs out of the pack
- BAKE.21 — The Arda read stage: memoized shapefiles, one rasterise, a cache keyed by what `make()` reads in two levels, `relief_read` through the stage, a local `Random`
- BAKE.22 — Kernels and checks say what ran: one native cache keyed with the compiler version, a loud fallback, `kernel` in the story report, one switch, a parity test that fails rather than skips, `verify` returns records

## Acceptance

- Each draft is split into its own FIX/FEAT (keeping the draft name in the title), merged into an existing ticket it
  extends, or closed here with a reason.
- This ticket is done when no draft is left unsplit.

## Validation

None of its own: each split ticket carries its own.

## Decisions and evidence

- First to split: BAKE.1 and BAKE.4 (one day each, each removes a live or latent defect), then BAKE.2 and BAKE.3.
- Map of the code all reviews read first: `mume3d-knowledge/proposals/review-2026-10-28/map/MAP.md`. Its D2 ("ten-plus
  ground-height functions") overstates: checked 2026-10-28, `GroundHeight` is the one API (212 calls in 70 files);
  what is left is ARCH.13.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: dirty (this file)
Implemented: nothing; umbrella only
Validation: none
Next action: split the first items named above
Blockers / unverified: none
Proposed TODO / changelog text: none
Merged in 2026-10-29: FEAT.111 (partial offline bake = stamp-resume + manifest (BAKE.2/BAKE.4))

## Closed 2026-11-03

Every draft is done, split or closed with a reason. The last two:
- BAKE.5: the wrap-up landed in release 2026-11-03aq (940de3412). Door thresholds are no bank fault. The hand streams RV.1/RV.5
  drop to the lower land in a few falls. water_bake.step_rivers() exists (fires nowhere today). Census on main after it:
  R1 133, R1 ledge 85, R2 19, R2 ledge 21, R8 124, ratchet lowered to those.
- BAKE.10: steps A-E, C3 (P1 code_stages, G1-G3) and the stamp reconcile on main; F analysed (no gain, FEAT.182); G parked by
  the user.
Left over, each in its own record:
- the Lhun-mouth sea-level hollow and the 8437 low ground beside RV.1's end pool: FIX.362 (hollows beside water fill to the
  water's surface);
- Misty Swamp 112393 over 112224: the higher pool's west rim stands over the lower room's land (5 R2 and 11 R1 points), it
  needs a rim-inset rule: FIX.362;
- water depth per kind: FEAT.184;
- rooms to read first (a pond dive, a pool below a waterfall, Trail at a Cave, Mountain Stream as a gorge): MAPEDIT.319-322;
- G (stage-2 tile reuse, parked) and the output-changing tile order: FEAT.182.

