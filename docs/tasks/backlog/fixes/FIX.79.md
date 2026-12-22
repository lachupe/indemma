---
id: "FIX.79"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.79"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1683-1695"
closed: "2026-10-29"
---

# FIX.79 Stepping out of the Small Hut (7730): the body lands under the ground of Base of a Cliff (7623), no soil under the hut

## Current triage

Hut soil and map-wide arrival ground fixed; sole listed remainder is user look. Low-camera view belongs to MAPEDIT.12.

Evidence: ["TODO.md:1683", "git 08808d7f", "tests/walk_ground_smoke.gd"]

## Closing evidence

Closed 2026-10-29 as done: the hut's soil and the landing height are fixed (08808d7f, tests/walk_ground_smoke.gd), and the only remainder, the user's look at 7730, is recorded as accepted in MAPEDIT.7 ("7730 correct", Status: done). Triage 2026-10-29 (critic-tickets D1-8).

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1683–1695

- **FIX.79 Stepping out of the Small Hut (7730): the body lands under the ground of Base of a Cliff (7623), no soil under
  the hut** (F H · U H · I M · C S) *MAPEDIT.7*: the walk out of a small building lands the body near the next room's
  edge at a height below the drawn ground (GroundField.surface()), so the eye sinks and sees through the land; the hut
  stands with no soil skirt under it on the slope (R.3 P3). Find why the landing spot's height is not the drawn
  ground's (the walk's end point, the room's floor vs the eased land at the edge, the cliff's relief), fix both ways,
  and give the hut its soil. Owner: Map soil.
  **The soil (R.3 P3, 2026-10-05):** done, the hut's south edge meets Base of a Cliff's ground; see docs/history/todo-done-2026-10.md
  **The landing height is fixed on main since 2026-10-04** (08808d7f, CHANGELOG "FIX.79: a body walking into a room
  stands on its drawn ground"; the paragraph above predates its landing): Walker.player_spot() stands on the room's
  drawn ground, map-wide. tests/walk_ground_smoke.gd holds 7730 -> 7623 and back within 0.1 (green on a3d74a58,
  2026-10-08). Left: the user's look at the hut (nothing rendered); a view through the land from a low camera there is
  MAPEDIT.12's keep-out.
