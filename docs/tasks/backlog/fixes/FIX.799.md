---
id: "FIX.799"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-02
Commit: none
Implemented: nothing yet
Validation: none
Next action: read under_mouth()/face_spans() and measure how many of the 266 the mouth's laid land covers within ACROSS.
Blockers / unverified: whether the mouth's land reaching the line closes it in play (a lip may be walkable).
