---
id: "BAKE.121"
kind: "bake"
status: "open"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.311"]
owner: "unassigned"
---

# BAKE.121 — A normal bake redoes only the changed tiles
## Goal and scope

The user, 2026-11-17: "why development takes so long ... a lot of iterations, build-bake, build-bake ... bake takes often full 40
minutes". On 2027-01-01 the user answered "yes" to cutting this ticket down to "a normal bake redoes only the changed tiles"
and dropping its trial bake parts.

Outcome: after a small map edit the normal bake solves again only the tiles the edit reaches, with the same bytes as a full bake.

- The map-wide solves (fit, room heights and story, room planes, side kinds) still run whole; their results per room or cell are
  compared with the kept bake, and an equal one is not touched (exact, or a tolerance already in use: 1 mm, PLANE_TOLERANCE).
- The touched set grows by the reach of each later stage (MARGIN_CELLS, water reaches), as bake/touched.py does.
- Each later stage solves again only the tiles the touched set meets and takes the rest from the kept bake. A solved tile whose
  output and boundary equal the kept tile's stops the chain there.

Dropped on 2027-01-01: landing a verified trial without a new bake (old part B), trial bakes beside a package (old part C), the
trial, pictures, checks cycle. History of this file holds their text.
Constraints: docs/contracts/bake-rules.md; no trial bakes.

## Acceptance

- After a one-area map edit the normal bake redoes only the tiles the edit reaches, and its log says how many of how many.
- Its output is byte for byte that of a full bake of the same inputs.
- The time target is set with the plan, from the times of the next full bake; the 2026-11-17 figures are out of date.

## Validation

Tests of the touched set and of the early stop at a tile's boundary. A recorded one-area map edit in a normal bake, timed, its
bytes compared with a full bake of the same inputs. When that full comparison runs is asked of the user first.

## Decisions and evidence

- Filed by the desktop coordinator on the user's word ("Write the ticket"), 2026-11-17.
- Existing pieces to build on: bake/touched.py + bake/planes_keep.py (height edits: rooms moved >= 1 mm, grown 32 cells, the
  surface and planes tiles they meet); --surface-cache (surface tiles reused when their constraints are the same); kept
  release / kept trials and bake/stale.py plan (stage-level skip / --from-stage); preview.stamp (head, tracked-diff hash).
- The planes tiles form a near chain (each held at the land round it, north to south): without the early cut-off one changed
  tile redoes every tile after it.

- 2027-01-01: the user said "yes" to the narrower goal above.

## Handoff / resume

Updated: 2027-01-01 Europe
Commit: none (ticket only)
Implemented: nothing yet
Validation: none
Next action: after the next full bake, list per step what a one-area edit redoes today, then price the work and ask the user to start
Blockers / unverified: what the keeps built since 2026-11-17 already cover
