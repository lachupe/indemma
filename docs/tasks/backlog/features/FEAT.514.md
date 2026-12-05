---
id: "FEAT.514"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-05 (night)
Commit: in progress
Implemented: commit A
Validation: pending
Next action: commit B
Blockers / unverified: none
