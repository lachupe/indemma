---
id: "FIX.936"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.936 — No input stamps on stored results: place readings' bundle_hash, the readings layers' input sums, people.json inputs, props digest (a pure key rename made each look stale)
Area: stored results that carry a stamp of their inputs: data/world/readings/places/*.json `bundle_hash` (tools/place_reading.py bundle_hash()), data/overlays/readings_light.json and readings_materials.json (input sums, digest), data/world/people.json `inputs` (removed by FEAT.514's exporter at the next bake), data/overlays/props.json.gz (digest); and the tests that check them (*_fresh)
Depends on: FEAT.514 (the piece store)
Owner: unassigned
Branch / worktree: text/followups-915 (this record only)

## Goal and scope

The user, 2026-12-05 (verbatim): "results do not have to know which inputs exactly caused them" and "We should never reference the map hash".
The keys915 landing (85dc3bf31) needed four resumes, each from such a stamp: FIX.915 changed only the spelling of 958 rooms' keys, and every stored result that hashed its inputs read as stale (64 place readings; then readings_light/materials' sums of those files; then people.json's sum of readings_materials; props.json.gz's digest is re-baked by the package). No fact had changed.
Remove the class at its source: change is detected at the input (the store's ingest, read-on-write) and at the result (a piece's bytes); a stored result does not carry its inputs' sums. For each stamp, decide (a) drop it (the step is in the store and re-runs from its queue), or (b) where a result costs money or a person's time to remake (the place readings: an LLM read), keep a record of what was read in terms of FACTS (room facts, not file sums or key spellings) so a pure rename never stales it. Then the *_fresh tests become rule tests or are deleted with their stamps.

## Acceptance

- No stored result in data/ carries a sum of an input file (a ratchet test, 0).
- A rename of room keys (the FIX.915 case, replayed on a made-up map) stales no stored result.
- The place readings know when to re-read by their rooms' facts, not by a hash of keys.

## Validation

The named tests; tools/quick_gate.sh; for F3/FIX.936, a bake of a map with one room moved that needs no other tool run first.

## Decisions and evidence

- 2026-12-05, coordinator: filed after the keys915 landing (Bake reshaping).

## Handoff / resume

Updated: 2026-12-10 (local time)
Commit: working tree on `fix/936-no-input-stamps`. Git could not create the worktree's index lock on the read-only filesystem.

Implemented: the light, materials and props writers omit their `inputs` headers, and their shipped data files lose only that key.
Removed the stamp-only freshness tests, the digest-based landing checks and the digest guard from the props placement rule test.
The props layer is an input to the world bake. Layer updates go through `tools/props_bake.sh` before landing, and a conflicting props
file needs an explicit resolution now that the package no longer regenerates it from a failed stamp check.
FEAT.514 already removed `inputs` from the people exporter and the shipped people file. Its reader accepts a legacy file with the old
header. ADR 0256 D1 records the no-input-stamps decision.

Validation: 69 Python tests passed across `test_stored_input_stamps`, `test_overlay_layer`, `test_folk_people`,
`test_props_frontage_rule`, `test_tools_conventions`, `test_gate_phase`, `test_handover_check` and `test_transform_rules`.
The fixtures exercised the four writers with both room-key spellings. The ratchet scans stored JSON and JSON Lines, including gzip,
with zero budget for the three removed digests or for an `inputs` header on any of the four results. Its other ceilings reflect the
stamps still present under `data/`, including 560 `bundle_hash` fields across readings and reading artifacts. The facts registry check passed.

Next action: option (b) for the place readings. Replace their retained `bundle_hash` with a record of the room facts read so a pure
key rename does not force a reread. Lower the ratchet as that slice and subsequent stamp removals land.

Blockers / unverified: the index is read-only. Godot, the real-map props placement check, the bake and the landing were outside this
slice's verification.
