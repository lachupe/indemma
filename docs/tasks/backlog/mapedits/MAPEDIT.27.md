---
id: "MAPEDIT.27"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.27"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "300-312"
closed: "2026-11-02"
---

# MAPEDIT.27 The land under the miniatures flows into their rooms

## Current triage

Client footprint terrain correction implemented; bake-class clearing is unit-tested but next actual bake and game look remain.

Evidence: ["TODO.md:300 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 300–312

- **MAPEDIT.27 The land under the miniatures flows into their rooms** *the user, 2026-10-11: "Miniatures often have a
  slight issue with this back terrain flowing into the rooms" (13789 Inside the Gate, the Dunland village slot A015,
  space:mume:10514720) and "Same issue with the back texture in the room 13696 or west of it" (a pale sheet of land
  over the water at the Wooden Bridge 13767, A018, space:mume:8752658)*. The user chose (c): (b) the client lays the
  land level now, and the bake clears the classes too, for the next bake. **(b) done 2026-10-11, branch
  miniature-ground**: LayoutLand.settled_heights() lays every miniature standing on the land (211 on adra.xml; the
  64 all caves, tunnels or water left as they were) 0.05 under its lowest floor, its bridges' and rooms' water dipped,
  the land round it eased over a ring of a cell with a wandering line; SettledLand.drawn_classes() lays the footprint
  with the miniature's own ground (the commonest of its open rooms', FIELD for houses alone; not its anchor's, which
  for A015 is the ford). Census: land over the floor in the open part 12 -> 0 (16 counted with the rooms' texels),
  a class not its own 29 -> 0 of the 211 (10 of the 29 are caves, whose land is the hill, left out on purpose).
  **Waiting for the next bake**: tools/world_bake.py clear_footprint_classes() clears forest and water under the
  footprints (unit-tested; no scratch bake run). Not seen in the game: no picture was taken.

## Handoff

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

Status then: needs-verification. The bake's part ran: clear_footprint_classes() cleared forest under 243 and water under
177 footprint texels (world.json heights.footprint_classes_cleared). Pictures: MAPEDIT.27-13789-orbit (A015: the dark
land that flowed into the yard beside its wall is gone), MAPEDIT.27-13767-orbit and -13696-orbit (A018: the pale sheet
of land beside the Wooden Bridge 13767 is unchanged by the bake, so it is not the classes: still to trace, client
SettledLand/LayoutLand). For the user's eye: both places. Undo: none of its own (the code landed 2026-10-11).

### 2026-10-16 bake-mapedits, round 2 (the user's answers of 2026-10-15; same branch, one combined bake)

After merging main (aaccd26c4) into the branch; the bake into data/world and tools/found_refresh.sh as the integrator's delegate (restamp: the same land). Pictures off-screen (xvfb-run, Forward+, shipped layers) in /home/aza/mume/captures-2026-10-15/bake/.

The drift (the user: a portal cave's footprint should NOT level the land above it; "Ok, though not sure about this
one"): narrow and reversible, by hand on the two places only: The Troll Caves (cave:mume:4696707) and The Zaugurz
Outpost (cave:mume:4037107) take a hand `footprint` of the one cell across their way in (365,-139 and 452,-42, where
the mouth stands) in place of the 144 and 60 cells found.json had given them since 2026-10-11 (the Outpost's 60 were
the glacier-caves area's Pandora shape: pandora_areas_smoke's footprint_added 6 -> 0). The bake and the client read the
same footprint, so the flat plate and its straight edges are gone in both: the land over the caves is the mountains'
own shape again (the land under the cave rooms' old cells 40-87 higher than the plate). The mouth cell stays a
levelled pad, as every cave mouth's. The other 35 portal caves (footprints of 1-4 cells) are unchanged: whether the rule
should be general is for the user. In the open land now: a lake of Arda's water by the Glacier Snout, east of the
Troll Caves' mouth, no longer under a footprint. world_surface_smoke's laid cells: glacier-caves 1, creaking-stream 0.
Pictures: DRIFT-119109-troll-caves, DRIFT-8594-zaugurz, DRIFT-113437-tent-camp: -before (main), -drift (round 1, the
plate), -after (now); the tent camp is unchanged throughout. Undo: drop the two `footprint` lines, found refresh, bake.

### 2026-10-15 MAPEDIT.30 (branch miniature-land): the land drawn between the texels

The census above read the land at the texels' middles. The shader reads it between them (2 texels a cell), so the
texels a room of the world beside a footprint keeps reached half a texel into it: measured on the land as drawn
(bilinear, LAND_UNDER under it, `tests/miniature_ground_smoke.gd` `drawn_over()`), 114 rooms in 80 of the 209 standing
miniatures stood under it on main, Inside the Gate (13789, this ticket's own room) by 2.24; 109 in 79 after this
ticket's pending bake (branch worktree-agent-a912028c11e0dbb07), so the bake does not fix it. MAPEDIT.30 caps the
texels round each footprint (`LayoutLand.edge_caps()`, the second ring along a wandering line, undone for an
undiscovered miniature; under a room of the world 3.0 at most): 10, all beside a cliff, 13789 among them at +0.48.
Pictures `/home/aza/mume/captures-2026-10-15/miniature-land/{before,after4}/MAPEDIT.30-13789-*` (off screen): the land
wedge over the right half of the gate wall is gone; a low wedge remains at the ground's south-east corner. This ticket's bake (the classes) is still
pending; its visual check is still the user's.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
