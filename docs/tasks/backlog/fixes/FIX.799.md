---
id: "FIX.799"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d87dd699b719 2026-12-03"
stage: "shots"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.799 — Cave mouth holds: 266 lines held 'mouth' with no piece, prove them by spans (T4)
## Goal and scope

The side pass holds 266 land lines "mouth" (side_pieces.run(), side_small.under_mouth(): the cave mouth's lip of land on the side line)
and lays no piece on them; side_checks.holder_stands() proves the hold without looking (any reason but model/twin returns True). Some of
them may be open lines the player can walk past. Measured 2026-12-02 in storage/houses-sides-1202/census.txt (held "mouth" with no piece: 266).

The houses track (FEAT.271 plot, FIX.793 T4) proves icon and gem holds by the spans their model stands on (bake/side_takers.py,
side_checks.holds_cover(): no open stretch over GAP_MOST outside the spans). Fable's review (2026-12-02, storage/houses-sides-1202/
fable-review.md) kept mouths out of that track: "If T4 turns red on mouths, that is a new ticket, not a wider slice."

Owned paths: bake/side_small.py (under_mouth, face_spans, mouth_spans), bake/side_pieces.py run() (the "mouth" hold), bake/side_checks.py
SPAN_HOLDERS. Coordinate with Cities (FIX.793 S3 owns the rest of T4: mouth and frame_left).

## Acceptance

- A "mouth" hold is proven by holds_cover() on the spans the mouth's laid land stands on (mouth_spans()), the rest laid as a course, as
  E21 rule 2 (face_spans(), `trimmed`) already does for a mouth's own face; one path for both.
- T0 lists every "mouth" hold left open; the count goes to 0 by rule, with no recorded number.

## Validation

tests/test_side_takers.py style contract tests; a side_pieces dry run (report) before/after; quick_gate.

## Decisions and evidence

- Fable's houses review (2026-12-02): one span rule for every holder; mouths out of the houses track's scope.

## Handoff / resume

Updated: 2026-12-03 (Cities, fix/walls-s4-793)
Commit: fix/walls-s4-793 (with FIX.793 S4a)
Implemented: side_small.mouth_hold(): a side held "mouth" carries the spans the mouth's laid land stands on (mouth_spans(), the face's
footprint or the closed side's), proven by holds_cover() (SPAN_HOLDERS gains "mouth": unproven_holds() fails one left open); where the land
leaves more than GAP_MOST open the side is laid as its course past the spans (the `trimmed` path of E21 rule 2, one path for both). A cave
way's own face drawn as the knob is held "knob" (the rock is that way; no footprint to prove).
Validation: side trial on the S3 edges: held "mouth" 160 -> 115, the rest laid as their course past the mouth; T0-T10 0; tests MouthHold in
tests/test_side_small.py.
Next action: none (lands with S4a).
Blockers / unverified: whether a lip the land lays on the line is walkable in play (the census reads it closed).
