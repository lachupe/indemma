---
id: "FIX.603"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.603 — Palisade ring: the runs beside a gate are squeezed short pieces, thinner and denser than the ring
## Goal and scope

The user, 2026-11-21 at 12998 (Dunlending village): "Sides of the gate are lower than the rest of the palisade". The
Dunland gate model (`Settlements.RING_GATE_DUNLAND`, also BRONZE) has short, lower log wings beside its posts. A quick fix
(landing s1121c) cuts the ring's run only at the posts (`opening` 3.8), so the run stands full height up to them. But the
short spans between the corner piece and the gate posts get one run piece squeezed to fit (`PalisadeRing.build()`:
`piece_length = span / count`), so its stakes read thinner and denser than the rest. The user: "not quite ... not that bad".
Owned: src/runtime/rooms/palisade_ring.gd, tools/found_gd/rooms/settlements.gd.

## Acceptance

- Beside a ring gate the palisade has the ring's own height AND stake spacing: no squeezed or stretched run piece
  (e.g. cut runs at the piece's own length and let the gate's wings or a post fill the rest, or a gate model whose
  wings match the run).
- Pictures at 12998 (from 12998, and from outside) judged on the whole ring.

## Validation

A rule smoke (palisade ring fixture): every run piece's scale along its length within ~10% of 1. Off-screen pictures at
12998. No bake needed (game only).

## Decisions and evidence

Before/after pictures: storage/tmp/s1121-shots (dun_side.png, gate_side.png) on the laptop.

## Handoff / resume

Updated: 2026-11-21 CET
Commit: none
Implemented: none
Validation: none
Next action: implement
Blockers / unverified: none

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check, and the ticket says nothing was implemented

Look at: room 12998 (Dunlending village) gate: the palisade runs beside the gate are as tall, thick and spaced as the rest of the ring

Pictures:

Pipeline 2026-12-01 (ticket cleanup): branch feat/gems-global gone (2026-12-01); back to the open pool.

### Slice lane5a (2026-12-03, branch fix/lane5a-towns): stale, already on main

Checked in code on main 859f3b20c: the fix is there (it came in with the history snapshot aed458f61, so the record never
saw it land). `PalisadeRing.build()` no longer shares a span out as `span / count`: `run_count()`/`run_length()` keep each
run piece within `RUN_STRETCH` (10%) of its own length, `run_pieces()` sends what is left past a free end into the corner
piece (never past a gate post), and a gate's lower wing with no run from its post gets one. One owner: `src/runtime/rooms/palisade_ring.gd`
(build() serves both the miniature ring and a gem's ring, `of_row()`). Rule test: `tests/gem_stand_smoke.gd` `_run_pieces()`
(every piece within RUN_STRETCH, the span covered, nothing in a gate's opening, a small ring's wing piece kept on its side).
No code change on this branch. What is left is the look only: pictures at 12998 (from 12998 and from outside), whole ring.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: cec808c194 FIX.603 stale; palisade_ring run_pieces + gem_stand_smoke _run_pieces; look only left
