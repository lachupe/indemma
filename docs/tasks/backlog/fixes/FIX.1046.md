---
id: "FIX.1046"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "19d0f0467a8c 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1046 — get_meta(name, null) logs an error when the meta is missing (settle errors on every carried-light change)
## Goal and scope

Godot's get_meta(name, null) takes a null default as no default and logs "The object does not have any 'meta' values
with the key" when the meta is missing. EntityView.set_carried_light read &"settle" that way: three errors in every
examine_popup_smoke run on main (2026-12-10). Six sources and four tests used the pattern.

Fact and owner: none (a Godot API trap).

## Acceptance

- TypedRead.meta(object, name) is the one reader of a meta that may be missing; no .gd file calls get_meta(name, null)
  (tests/test_meta_null_default_forbid.py, ratchet 0).

## Validation

test_meta_null_default_forbid; examine_popup_smoke without the settle errors; quick_gate.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/secret-faces
Implemented: TypedRead.meta; every null-default get_meta replaced.
Validation: forbid test green; Godot runs wait for pkg16bake.
Next action: gate with FIX.1043/1044.
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (19d0f0467a 2026-12-10 One reader of a meta that may be missing: TypedRead.meta; get_meta(nam); not re-verified by picture.
