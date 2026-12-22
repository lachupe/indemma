---
id: "FIX.114"
kind: "fix"
status: "superseded"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.114"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1344-1353"
closed: "2026-10-29"
---

# FIX.114 A room of the world a storey over the body's is not drawn; a dark slab beside The Great Gates

## Current triage

Old Great Gates world-upper-storey symptom predates gate miniature; reproduce on current layout before reviving, gate-specific facts superseded by MAPEDIT.13.

Evidence: ["TODO.md:1344 (live snapshot 2026-10-12)"]

## Closing evidence

Superseded 2026-10-29 by MAPEDIT.13: its own triage says the gate-specific facts are superseded by MAPEDIT.13, and MAPEDIT.13 records the user's acceptance at 17903 (2026-10-16: "the Great Gates of Moria, Looks very good!"). Triage 2026-10-29 (critic-tickets D1-21).

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1344–1353

- **FIX.114 A room of the world a storey over the body's is not drawn; a dark slab beside The Great Gates** (F M · U M
  · I M · C M) *the pictures of 2026-10-08 (captures-2026-10-08/mountains/mapedit13-threshold-from-16292-eyes-west-after.png,
  mapedit13-great-gates-17903-play-after.png)*: The Great Gates (17903) stands in the world a storey over Threshold of
  Moria (16350) since MAPEDIT.13, and from the Threshold or the dale east of it nothing of it is drawn:
  MapWindow.window_rooms() takes the body's storey (and a town's under it); the distant map draws the ground floor
  under an upper storey (MapHorizon.show_ground_below()), never an upper storey over the ground. The user wanted it
  "visible in the terrain as upper room". Straight over the body it would cover it from the map's camera: a rule
  would draw it only from the rooms beside, or cut open. And standing IN the Gates a flat dark blue-grey slab with
  ruled edges lies west of it at about the room's height, 30 units across (not traced: the Moria portal's
  footprint as seen from storey 1, or the distant map's tile of the cell west). Described, not chased.
