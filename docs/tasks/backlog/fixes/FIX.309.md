---
id: "FIX.309"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.309"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.309 — BAKE.8 Hand layers through one reader: hard stop on a broken layer, one id registry, statements path from the bake

From the 2026-10-28 review, FEAT.133 item BAKE.8.

## Goal and scope

A broken heights_hand.json used to bake as if the user had stated nothing. Ids could repeat across kinds, and a trial
given `--statements` took its set-in faces, ledges and planes holds from the shipped file anyway.

- `bake/hand_layers.py` is now the only reader of the hand layers: heights, land, rivers, sea_sides and
  terrain_facts_hand, plus the layout/readings elevation read.
- It stops the bake, naming the file and the error, on:
  - bad JSON or a repeated key;
  - a missing or repeated id (one registry per file);
  - an unknown statement kind (`STATEMENT_KINDS`).
- A missing file stays quiet.
- Provenance is checked in one place.
- `--statements` now reaches the planes stage and side_facts.
- `bake/readings.read_reading_facts()` is the one parse of the reading facts. Its map check is shared by
  load_reading_facts and story_orders.

## Acceptance

- tests/test_hand_layers.py: contract tests, plus a lint that fails on a second reader.
- The readers' outputs on the shipped layers are byte-identical to main's.

## Validation

- tools/quick_gate.sh passed: 57 Python modules.
- About 300 bake tests pass.
- Still to run: one release trial, which must come out EQUAL.

## Decisions and evidence

- "Unknown id" means an entry without an id, or a statement of unknown kind.
- The warp's fallback for an unknown summit id stays a log line (FIX.303 note in bake.json).
- A new statement kind must be added to `hand_layers.STATEMENT_KINDS`, or the bake stops.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: branch fix/bake8-hand-layers @ 920fb67fb, plus this record.
Next action: the release trial, which must come out EQUAL.
Left:
- the terrain_facts rename (reading_facts.py or height_facts.py);
- the layer table shared with overlay_schema.gd;
- the BAKE.2 audit hook proving that `--statements OTHER` opens no heights_hand.json.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed (TS-8 / bake gate records)
