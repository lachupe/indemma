---
id: "FIX.897"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.897 — Moria's 282 reading lines carry a was that was never a base: settle them with mstale keep so the known-lost list shrinks
## Goal and scope

282 of Moria's `local` hand lines (layout_hand.json, from the 2026-10-24 readings migration, reading S08's Pandora cells) carry a `was` equal
to their `at`, which was never the room's base: the stacking puts each room at its MMapper cell. tools/place_by_hand.py check therefore calls
them "the base of the room moved ... the hand's position still applies", and data/lost_places_known.json lists them since FEAT.79 (37926 A Damp
Side Passage, 37927 among them). Since fix/moria-base (wide2/cities, known_lost(): one rule for guard() and check()) they print as KNOWN
LOST and are not counted. Settle them at the source: answer each with mstale "keep" (`was` set to the stacking's cell), so the known list
shrinks and a real move in Moria is never hidden among them.

Fact and owner: hand.receipt / the hand layout's stale check, tools/place_by_hand.py (known_lost(), check()).

## Acceptance

- Every Moria `local` line's `was` names the stacking's cell; `place_by_hand.py check` over space:moria reports 0 KNOWN LOST for them.
- data/lost_places_known.json loses those entries; the hand positions are unchanged (space_dump of space:moria identical before/after).

## Validation

space_dump --space=space:moria before/after (identical); place_by_hand.py check on a watch spec of Moria's 316 local rooms
(<storage>/wide-1203/moria/moria-watch.json); tests/test_place_by_hand.py; quick_gate.

## Decisions and evidence

- Cities, 2026-12-04: bake1204b's preflight reported 37926 "moved from (106,-205,-6) to (91,-233,0)". A space_dump of space:moria at
  35aa4bd0d and 570a0b780 is identical (1366 rooms): nothing moved; the line's `was` was its own `at`. Evidence and probe logs:
  <storage>/wide-1203/moria-base-STATE.md, <storage>/wide-1203/moria/. 295 of 316 Moria local rooms print KNOWN LOST, 0 stale, 0 new lost.

## Handoff / resume

Updated: 2026-12-04 (Cities)
Commit: none
Implemented: nothing; ticket only.
Validation: none yet.
Next action: write the mstale keep spec for the 282 lines, prove space:moria unchanged, shrink lost_places_known.json.
Blockers / unverified: none.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: FIX.832 slice a/b answers each hand line, plans to delete lost_places_known.json (still present, place_by_hand.py:483)
