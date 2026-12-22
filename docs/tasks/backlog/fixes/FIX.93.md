---
id: "FIX.93"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.93"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1417-1439"
closed: "2026-11-02"
---

# FIX.93 Six shared sides in the Misty block where two eased grounds do not meet

## Current triage

All six known eased-ground seams fixed; KNOWN_OFF_SIDES empty and test green. Neighbor/open-cell step presentation not seen remains.

Evidence: ["TODO.md:1417", "tests/ground_edges_smoke.gd", "tests/ground_edges_smoke.gd:576 KNOWN_OFF_SIDES empty"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1417–1439

- **FIX.93 Six shared sides in the Misty block where two eased grounds do not meet** (F M · U M · I M · C M) *the
  test audit, 2026-10-08; found by making tests/ground_edges_smoke.gd's check able to fail (it was
  `off_sides.size() < 8`); not chased*. Two rooms beside each other that both ease down to the land are to stand at one
  height along their shared side (within 0.01 of where their reliefs alone met). Of 3,453 such sides on adra.xml six
  are further apart with the easing than without it: A Bend in the Road | A Road up a Mountain (7638|7637) 3.26;
  Misty Mountains (8227|8228) 2.43; Mountain Peak | Misty Mountains (8223|8225) 1.35; Narrow Ravine (7897|7898) 0.73;
  On Top of a Mountain (8338|8337) 0.10; Mountain Peak (8233|8231) 0.03. All twelve rooms carry a `relief_scale`
  (data/overlays/relief_scale.json), four pairs at two different scales (1.0|0.75, 0.7|1.0, 0.8|1.0, 0.7|0.8), and
  three of the lower rooms a relief climb (8.1, 13.8, 9.9). Leads: either the eased edge is worked out at each room's
  own relief scale, so two scales do not agree along a side (a seam in the drawn ground, hidden or not by the ledge's
  face there), or the test's ruler (TerrainFacts.ground_height() with the room's relief and edge) leaves the scale out
  and the ground as drawn does meet. Not looked at in the game. The test holds the six by name (KNOWN_OFF_SIDES): a
  seventh fails, one that meets again is said.
  **Fixed 2026-10-08 (branch walls, after the ledger's diagnosis and an adviser's read).** The fade near a ledge was
  the one term of eased_edge()'s mask that was a fact of the room, not of the cells: only the ledge's own room faded
  out near the cell across it. Now TerrainFacts.ledge_between(): a cell beside the room is faded near where a ledge
  crosses the line between the two, drawn by either room, and a cell on the diagonal where a ledge crosses the line
  between it and either cell beside the room that it touches. 36 of the 3,937 eased rooms of the world read a
  changed fade (62 rooms draw a ledge); their ground moves within 4 units of that corner only. ground_edges_smoke
  holds no side by name (KNOWN_OFF_SIDES empty; all six meet); ground_audit_smoke, elevation_smoke (its golden
  raised_rooms.json unchanged), ledge_smoke, redhorn_pass_smoke, terrain_smoke pass. Not seen: the seam was one corner
  over 3 units and does not show in a picture at room size; where the neighbour now keeps its height at that corner
  it stands a step over the open cell beside it, as the ledge's room already did (7638: about 3.3).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
