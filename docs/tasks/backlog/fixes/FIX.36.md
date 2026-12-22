---
id: "FIX.36"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.36"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2635-2658"
closed: "2026-11-02"
---

# FIX.36 Culling and cliffs in the NOC area are not quite good

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2635 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2635–2658

- **FIX.36 Culling and cliffs in the NOC area are not quite good** (F H · U H · I M · C M) *the user, live test
  2026-10-03, two pictures in archive: tasks/live-test-2026-10-03/ (git tag docs-archive-2026-10-21) (noc-culling-1.png, noc-cliffs-2.png)*: at Broken Trail
  (#8444, mume 10125915, Mountains). From the room, the view out of the rock shows the land beyond as torn sheets and
  pieces hanging in the sky (faces missing or seen from behind, the ceiling cut wrong). From above, cliff walls stand
  as tall flat curtains, a jagged rock mass ends in vertical spikes over the green, and a plateau stands on pillars.
  Check the culling (camera cut, back faces) and the block's cliffs (S4 shoulders, scarps) there.
  **The view out of the rock fixed 2026-10-03** (CHANGELOG; pictures in archive: tasks/live-test-2026-10-03/fixes/ (git tag docs-archive-2026-10-21),
  before-/after-fix36-*): a scaled room's side pieces kept their vertical scale, so 8474's face stopped short over
  8444 and showed the block from below; all 131 scaled rooms' faces reach their floors now. **The view from above,
  open, options for the user** (after-fix36-from-above-no-land.png and -no-spaces.png show the causes): (1) scaled
  rooms never take the cliff look (GroundEdges.cliff_room needs a unit room), so their sides are flat slabs on the
  cell line: a, build a scaled room's side as one face at land scale and give it the cliff look (room_sides,
  map_room_view, ground_edges, map_window, terrain_facts); b, relief_scale 1.0 for rooms with a cliff side
  (tools/relief_read.py --scale-layer). (2) The tall flat curtain is the land: the re-baked heights drop 30-60 within
  one texel at the block's edge: smooth or terrace them in the bake, or a cliff treatment for the land. (3) The
  jagged mass ending in spikes is a portal footprint's ground (cave:mume:2547805, patch:mume:15758418) laid at the
  entrance room's height over lower land: seat it on the land as miniatures are (FIX.18), or move the placement.
  **The user chose 2026-10-03** (through the Coordinator; moved to R.3, docs/ground-unification.md): (1) "If it's just
  one room, it should be in stead squeezed on the trail / land of the parent room, most of the time. Otherwise the
  cliff": a lone scaled room sits on its parent room's trail or land, not raised on its own slab; a group of them gets
  the cliff look, one face at land scale (a, not relief_scale 1.0). (2) Rock face on steep land: keep the drop, give
  steep land a natural rock look with an uneven top line; no smoothing, no terraces. (3) Seat it on the land, as
  miniatures are (FIX.18), one rule for every such entrance.
Fixed: the view out of the rock 2026-10-03; the user's three choices below built: (2) 2026-10-04 (R.3 P1b, branch soil-land), (3) 2026-10-05 (R.3, soil-r3tail), (1) 2026-10-05 (R.3 P2, soil-p2). All unseen (nothing rendered): needs the user's eye. History in docs/history/todo-done-2026-10.md

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
