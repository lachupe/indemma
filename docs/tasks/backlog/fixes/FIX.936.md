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

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: list every stamp (grep the *_fresh tests and the writers of `inputs`, `digest`, `bundle_hash`), then decide (a) or (b) per stamp with the store's slice plan
Blockers / unverified: none

## Branch review 2026-12-16

Branch origin/fix/936-no-input-stamps (reviewed 2026-12-16): WIP slice, 'held, not for landing': drops the `inputs` stamp headers from the readings_light, readings_materials and props writers and data and removes the stamp-only freshness tests (69 Python tests passed); rebase and regenerate the three data files with the writers rather than merge them (props.json.gz is binary, overlay_layer.py was reorganised by PERF.91); left: option (b) for the place readings' bundle_hash (560 fields) and lowering the ratchet; medium.
