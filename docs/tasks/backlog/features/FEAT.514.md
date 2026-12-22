---
id: "FEAT.514"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "aab58339c797 2026-12-05"
proven: "2bf649aadea6 2026-12-07 test_bake_layering.py,test_bake_manifest.py,test_code_stages.py,test_ingest.py,test_mapxml.py,test_piece_store.py,test_room_key_stable.py,test_transform_rules.py"
closed: "2026-12-07"
---

# FEAT.514 — Piece store slice 1: SQLite results store, read-on-write ingest of the map and hand layers, people and reading facts as the first transformers (option A, the user 2026-12-05)
## Goal and scope

The user (2026-12-05, verbatim): "Ok, this sounds good. I am off to sleep. Consult with fable and implement this switch, please. Be
careful, but persistent". The switch (storage/bake-model/FABLE-STORAGE-ADVICE.md, option A): inputs stay text in git, intermediate
results live in a local SQLite piece store never committed, releases are store artifacts. This ticket is slice 1, following
`<storage>/bake-model/SLICE1-PLAN.md` (Fable's; decisions D1-D9) literally, in three commits:

- A: people.json and reading_facts.json lose their run stamps (people.json `inputs`, reading_facts.json `map`, `reading_counts`,
  `contradictions`, every fact's `rev`); folk's own freshness check goes (D2: stale.py's `arg:people` is the one answer).
- B: `bake/store.py` (the store), `bake/ingest.py` (inputs into pieces, read-on-write), `bake/transform.py` (the driver),
  the transformers `bake/transform_people.py` and `tools/transform_facts.py`, `tools/pieces_proof.py` (the real-map proof), ADR 0256.
- C: the bake's recipe calls the transformers; the old whole-map writers (`folk.write_people()`, `terrain_facts.readings_everywhere()`)
  are deleted, a ratchet-0 test forbids another writer (principle 1).

Fact and owner: `place.people` (owner `bake/folk.py:build_people`, the rules; its one writer the transformer's export); the reading facts
(rules `tools/terrain_facts.py:reading_facts`, one writer the facts transformer's export).

## Acceptance

- Cold store export == commit A's whole-map writers, byte for byte, both files, on the real map (tools/pieces_proof.py).
- Incremental export after an edit == cold export of the edited inputs == the whole-map compute (moved room, area change, rename that
  changes a fact, a per-room hand entry, a group hand entry).
- No result carries a map hash or an input stamp; no second writer of people.json or reading_facts.json (ratchet 0).

## Validation

Python only (workers do not bake): `tools/py_tests.sh`, the new tests (tests/test_piece_store.py, tests/test_ingest.py,
tests/test_transform_rules.py), `python3 tools/pieces_proof.py` (output below). The coordinator runs quick_gate and the landing bake
(its people.json == `python3 -m bake.transform_people` on main's inputs).

## Decisions and evidence

- D1-D9: Fable's, overnight (SLICE1-PLAN.md; ADR 0256).
- Worker decides, overnight: the facts transformer lives in `tools/transform_facts.py`, not bake/: bake/ imports no tools/ module
  (tests/test_bake_layering.py, ratchet 0) and its rules are tools/terrain_facts.py's. The recipe runs it as `tools/transform_facts.py`;
  `CODE["facts"] = ("transform_facts",)`.
- Worker decides, overnight: the raw room/exit parse is `bake/mapxml.py raw_rooms()` (the map's one XML reader, tests/test_mapxml.py
  ratchet 0); mapxml.rooms_of() drops attributes and unknown children, so the ingest does not read through it. The ingest test's
  "independent dump" is the Python source the made-up XML is written from (no second XML parse in tests either).
- Worker decides, overnight: the transformers compute from the ingest's in-memory loads of the same transaction (`Ingested`: the two
  loaders' maps, the readings, the layer documents), which are byte-equal to the `room.rr` / `room.pm` / `reading` pieces by construction
  (tests/test_ingest.py holds a set and a record round trip); reading them back from the store would only cost time (D6, D7).
- Worker decides, overnight: reading_facts.json's `generated_by` is `tools/terrain_facts.py reading_facts(), every room the mask, area "*"`
  from commit A on (true before and after commit C); people.json's `tool` stays `bake/folk.py` (the rules).
- Worker decides, overnight: `folk.build_people(mm, docs, space_rooms, keys)` drops the unused `source_hash` argument (FIX.915 left it);
  bake/folk.py and bake/readings.py leave tests/test_room_key_stable.py's KNOWN_MAP_HASH_CODE (it only shrinks).
- Worker decides, overnight: commit B lists store/ingest/transform/transform_people in tests/test_code_stages.py NOT_BAKE (no step runs
  them yet); commit C puts them in CODE and drops those lines.
- Proof at commit B (tools/pieces_proof.py, real map, 2026-12-05 night), every line EQUAL:
  cold == whole-map rules; cold == commit A's writers (both files byte for byte); moved room 11998 1N (facts 290 woken, 0 changed);
  A Dusty Trail's area to the Shire (people 1 woken, 1 changed); Cliff Brink renamed Brink (facts 321 woken, 5 changed); a layout_hand
  culture (people 1 woken, 1 changed); an instances_hand site culture (5 rooms changed); each incremental == cold == whole-map.
  (The last case ran after an edit of bake/transform.py: a new code key woke every call of both steps and changed nothing else.)
  Log: `<storage>/bake-model/s1-logs/proof-B1.log`.
- Proof at commit C (old writers deleted; cold compared with build_people() / reading_facts() over the whole map in the files' form):
  cold == whole-map rules EQUAL; the same five edits EQUAL (moved 11998: facts 290 woken, 0 changed; area: people 1/1; Cliff Brink:
  facts 321 woken, 5 changed; layout_hand culture: people 1/1; instances_hand site: people every room woken, 5 changed, facts 0 woken).
  Log: `<storage>/bake-model/s1-logs/proof-C.log`. D5 held on every edit; stop rule 3 never triggered.
- Worker decides, overnight: reading_facts.json's helpers (its writer, `counts`, `unstamped`) move into tools/transform_facts.py, the
  one writer; terrain_facts.write() stays for terrain_facts.json. The step no longer prints `reading_counts` / `contradictions` (it
  computes the woken calls only); a whole-map report of them is the changes.txt slice's.
- Worker decides, overnight: tests/test_bake_manifest.py lets the transformers take `manifest.CODE_STOP` (their code keys, D8; no
  byte); tests/test_code_stages.py lists the five piece-store modules in UNREACHED (the steps run before world_bake.py).
- Python suite at C: 508 modules, 19 failed, every one also red before this branch's files (assets and baked files missing in this
  worktree: wallkits/meshy .glb, heights.json, height_fine.bin, cave_shell.bin; place readings' bundle_hash; props layer stale;
  world_bake_found's found sha; data/world_overlay.json's fp: keys, fixed on origin/fix/found-per-entry since).
- Fable decides, overnight (review of slice 1, `<storage>/bake-model/FABLE-REVIEW-S1.md`, verdict LAND AFTER FIXES; its "Recommended
  fix"): the reading facts step's reach is **whole map, per-piece compare**. Every run computes every room's facts (about 4 s) and puts
  them read-on-write, so later steps still see only the facts that really changed. Reason: F1, a moved room's old cell lived only in the
  memory of the ingest run that saw the change (`got.before`), so a people run first (bake/release.sh --probe) swallowed it and the facts
  step lost two facts (room 20818 Cliff Brink x 364 -> 464: a neighbour's "cliff" names Base of a Cliff); F2, the facts rules read
  data/vocab/terrain_kinds.json, directions.json and data/world/bake.json (step_max), neither pieces nor in the step's key. Deleted:
  `Reach`, the facts `wakes()`, `got.before`, `KEEP_BEFORE` and the mask. A transformer declares `REACH` (per call / whole map); the
  driver has one path for "every call". The people step stays per room. Recorded in ADR 0256. The per-room facts reach comes back
  only with the step's own old view in the store and those tables as pieces or in its key.
- Worker, with the fix: data/vocab/directions.json was no bake input at all (manifest INPUTS); added (stage `read`). A test audits the
  facts step's open() calls and holds every data/ file it opens to manifest INPUTS. The step prints the readings' counts and the
  contradictions again (as the old writer did). Rule tests: every edit in three orders (facts, people; people, facts; people alone, then
  both), a move that makes a neighbour's phrase name a second place, a changed terrain kind and a changed step_max (no piece changed)
  change the facts; on the old code the last three and the people-first order were red, now green.
- Worker: docs/contracts/facts.json gains the `reading.facts` row (owner tools/terrain_facts.py:reading_facts, record
  data/world/reading_facts.json, writer the transformer's export); no drawn_check in this slice (it needs a bake and Godot): FEAT.515
  (the drawn floors hold the held order facts). Unchecked rows 27 = the ceiling.
- Proof after the review fixes (tools/pieces_proof.py, real map; each edit in the bake's order and people first), every line EQUAL:
  cold == whole-map rules; moved 11998 1N (facts 0 changed); A Dusty Trail's area (people 1 changed); Cliff Brink renamed (facts 5
  changed); **Cliff Brink moved x+100 (facts 4 changed, EQUAL in both orders: F1's repro)**; layout_hand culture (people 1); instances_hand
  site (people 5 changed). Facts: every run 30,035 calls, 68,433 computed. Log: `<storage>/bake-model/s1-logs/proof-F.log`.
- Python suite after the fixes: 17 failed, all also red at commit C (missing assets/baked files in this worktree, place readings, props
  layer); none new. Log: `<storage>/bake-model/s1-logs/pyF`.

## Handoff / resume

Updated: 2026-12-05 (night)
Commit: in progress
Implemented: commits A, B, C (owner block: `place.people` and the reading facts each have one writer, the transformers' exports
`bake/transform_people.py` and `tools/transform_facts.py`; `folk.write_people()`, `bake.folk write`, `terrain_facts.readings_everywhere()`
and `--readings-everywhere` deleted; tests/test_transform_rules.py OneWriter forbids another, ratchet 0)
Validation: proofs at B and C all EQUAL; Python suite as above. No quick_gate (the parent session runs it).
Review fixes (FABLE-REVIEW-S1.md F1/F2) done: facts whole map, per-piece compare; proof all EQUAL in both orders.
Next action: quick_gate once, handover_check, PLEASE LAND. A NEEDS BAKE line is
expected (manifest CODE changed). The landing bake is the last proof: its people.json == `python3 -m bake.transform_people` on main's inputs.
Blockers / unverified: the first release bake on the store (Godot steps unchanged, not run here).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: the 8 pictures (11998 meadow by the river and boar pen, 20818 mountain ledge with the goat hut; north, south, overview, close) only show both rooms drawing normally with their mobs; none can show a SQLite store, ingest, transformers or one writer
Missing view: not a room picture: the landing bake's people.json and reading_facts.json equal to python3 -m bake.transform_people / tools/transform_facts.py on main's inputs, tests/test_transform_rules.py OneWriter green at ratchet 0
