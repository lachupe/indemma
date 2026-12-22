---
id: "FIX.774"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.774 — Hand items never dropped: suppress and remove take only the words' items
## Goal and scope

A room's `suppress` (and `remove`) dropped the hand's own items of the kinds it names (src/shared/map/map_overlay.gd
`_shown_items`), while the curators' manual told them to pair a hand look with its kind in `suppress`: 23 hand centrepieces in
20 rooms drew nowhere (feast tables, the obsidian and ebony thrones, marble counters, fountains, dwarven smithies, book shelves,
five Troll Warrens lines), and nothing recorded the drop. Rule (ADR 0210): a hand item always draws; `suppress` and `remove`
act on the words' items only. Step 1 of the props review's plan (storage/advice-2026-12-01-props/REVIEW.md, F1).

## Acceptance

- Every hand line of the shipped layers is among its room's props whatever the room's `suppress`/`remove` say
  (tests/hand_edits_hold_smoke.gd; on main 23 such checks fail).
- `suppress` still removes the words' items of a kind (tests/props_smoke.gd, plus a rule check that a hand item survives its
  kind's suppress and a remove of its id).

## Validation

props_smoke and hand_edits_hold_smoke (the latter's "no hand position ... newly lost" red is main's own, the same 15 rooms);
quick_gate; pictures of 113426 (the feast table, the ebony seat) and 24 (the obsidian throne) after landing.

## Decisions and evidence

The user, 2026-12-01: "Sounds like to me, that we need an exact hand placed items. Exact place, exact model, exact type, color,
scale etc. Hand placed without variants to remove, hide etc."; on the review's plan: "Recommended steps: start asap". ADR 0210.
Confirmed 2026-12-01 by tools/props_placed_dump.gd on 113426: the table and the seat absent, no fate.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: db11f80408 "FIX.774: stage package" on main; unstaged by FIX.791 for lack of landed proof; ADR 0210
