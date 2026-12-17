---
id: "FIX.1016"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e3372ef0ff70 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1016 — Room card: no row for a mount another character rides
## Goal and scope

The room card listed a mount another character rides as a row of its own ("ridden by X"). The user, 2026-12-09: "something is standing here, ridden by X - there are powwow actions for that. Remove the line from the room info." Path: `src/runtime/hud/info_bar.gd`.

Fact and owner: none (the room card's rows are `InfoBar.show_present_entries`)

## Acceptance

- A mount ridden by someone else has no row; its rider's row still says what it rides.
- Your own mount keeps its row ("your mount").
- A ridden mount that fights is listed.

## Validation

`tests/room_card_smoke.gd`; quick gate.

## Decisions and evidence

Fable's reading: the line removed is the mount's row, as a powwow gag of MUME's "…is standing here, ridden by X." removes it; the figure in the world stays. Your own mount stays because the user named X, another.

## Handoff / resume

Updated: 2026-12-09
Commit: branch feat/guide-words
Implemented: `InfoBar.ridden_by_another`; the "ridden by" state is deleted.
Validation: see above
Next action: none
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (e3372ef0ff 2026-12-09 FEAT.585: the guide's slides rewritten after the user's review, each p); not re-verified by picture.
