---
id: "FIX.441"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-11-11"
---

# FIX.441 — Wall tops and the green earth wall's crest are drawn with room-high kit walls, not low parapets and crests

## Goal and scope

FIX.71's rule (the user): the top of a city wall has a waist-high parapet, and Caras Galadhon's green earth wall a low crest, never a room-high wall. The game's own parapet and crest builders went with FEAT.67 S4c (the bake draws the sides), and their piece counts were rightly deleted from upper_storey_town_smoke (8d24c7ac5). The height rule went with them, and the shipped bake breaks it:
- 25 sides of 7 wall-top rooms (MapPresentation.wall_top(): 1703, 1710, 1750, 17856, 3779, 11466, 11573 south) stand 4.15 over their floor.
- 39 sides of 16 earth-wall rooms (MapPresentation.earth_wall_top(): 22024-22042, 22047, 22522-22525) stand 4.15.

Measured with RoomBuild.wall_top_by_bake() on main's side_pieces.bin, 2026-11-10.

## Acceptance

- Every closed side of a wall top stands under 2.0 over its floor; every closed side of an earth-wall top under 1.5.
- The check, in upper_storey_town_smoke (low_sides_check()), is green and lands with the bake change. It is ready in storage-notes/followup/parapet-check.diff: MapPresentation finds the rooms, so there is no room list.

## Validation

upper_storey_town_smoke with the check; an off-screen picture of Atop the City Wall and of a Caras Galadhon crest.

## Decisions and evidence

Found by the Fable review of 2026-11-11 (storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md, finding 10). The follow-up session restored the check (5755ba2fe) and took it out again (e791e6277) so that the exact belfry rule could land without a red.
- 2026-11-11: scheduled as phase 1 of docs/current/plan-landscape-2026-11.md (bug fixes now, P2.2 block 2). The wall-top parapet height rule (waist-high under 2.0, the earth crest under 1.5, never room-high) also needs a bake test in test_side_pieces (FIX.446).

## Cause and proposed change (step 1, 2026-11-11; no bake file edited)

Check: low_sides_check() in upper_storey_town_smoke is red on main's bake: 25 of 25 wall-top sides and 39 of 39 earth-wall sides read 4.15.

Cause, three links:
1. The edge bake does not carry the style. MapPresentation.side_style() (map_presentation.gd:764-769) returns "parapet" / "earth_wall" for a wall top's closed "stone" side, but the edge record keeps only closure_a.kind == "stone" and KitFace.of() (kit_face.gd:36) `cause` "stone"/"building"; nothing in kit_a/kit_b or the edges data says wall top or earth-wall top. There is no Python equivalent of wall_top() / earth_wall_top() (they need room words, layout and overlay), so the bake cannot know.
2. side_kits.decide() (bake/side_kits.py:165): a stone side that is not grounded (the walk stands over the town) does not become "field" (the low field wall) and so returns "lay" (or "client"); the same kit as a building's wall.
3. side_kits.modules() (bake/side_kits.py:481, the piece() call at :514) lays template-wall modules of MODULES height (4.0 to 4.15, tiers() at :338 only adds the drop). The role is kit_wall, 4.15 high.
The measured number is not geometry: SidePieces.wall_top() (side_pieces.gd:301) returns the constant KIT_TOP 4.15 (or PLAIN_TOP 4.4 for plain_edges), so wall_top_by_bake() cannot go below 4.15 whatever the bake lays. The fix must also let the bin carry the height.

Proposed change (needs the New Worker OK for the bake files):
- KitFace.of() (kit_face.gd:36, the GD side that writes kit_a/kit_b): add `"low": 1.6` for a wall top (MapPresentation.wall_top, the make "timber" watch platform too) and `"low": 1.2` for earth_wall_top(), absent otherwise. This is the single place that knows both rules; keep it a value, not a kind list.
- side_kits.decide(): a face with `low` is "lay" (kept), and record() copies it: `"low": min(f.get("low", 0) for f in given.values() if f.get("low"))` or 0.
- side_kits.modules(): at the top, before the slots loop:
```python
low = float(rec.get("low") or 0.0)
if low:
    # FIX.441: a wall top's parapet / an earth crest: one plain course, never a room-high module
    return [piece(P, g, "kit:%s:box" % file_of(fam, WALL, faces["a"], g.key, "a", 0), PLAIN, g.L / 2.0, 0.0, g.L, low, face_yaw,
                  looks[0], 1, ground_lo(g, ground), False)]   # same call shape as side_frames.py:221
```
  (a doorway on such a side keeps its modules; a wall top has none.) Role PLAIN is what side_frames.plank_pieces() already lays at any height.
- Bake output and game: add a per-edge `low_edges` byte (or a float table) beside kit_edges/plain_edges in side_pieces.bin; SidePieces.wall_top() (side_pieces.gd:301) returns that height instead of KIT_TOP for those edges. RoomSides.side_top() then meets the lid at the parapet, not at 4.15.
- Then the earth crest keeps its look: material from faces look (green earth) via the same piece look.

Bake test sketch (tests/test_side_pieces.py, class Closed; uses the file's room(), closed(), pieces_of() helpers; no real room ids):
```python
def test_a_wall_tops_closed_sides_stand_under_two(self):
    rooms = [room(0, 0, "CITY", "Atop the city wall")]
    edge = closed("r0", "north"); edge["kit_a"] = tk.stone("stone", "dwarven"); edge["kit_a"]["low"] = 1.6   # what KitFace.of() writes
    out = pieces_of(rooms, [edge], flat_ground())
    tops = [p.h + p.lift for p in out.pieces if p.role in ("kit_wall", "kit_plain")]
    self.assertTrue(tops and max(tops) < 2.0, tops)
    # and an ordinary kit edge of the same room without `low` is unchanged (still room high)
```
(a second case with low 1.2 asserts < 1.5). The helper names follow the file's existing ones; adjust to its real signatures when writing.

## Handoff / resume

Updated: 2026-11-11 (check round, worker 2)
Commit: see git log on fix/441-parapets
Implemented: parapet piece (KitFace low, side_kits.parapet, SidePieces.wall_top reads the laid height), lifted onto the higher floor, no corner post on a low side, a parapet beside a way that runs along it (3779's arches) is laid not left; the check skips framed entrances (an arch is no closed side).
Validation: preview_bake edges,sides on 75b767a9e + the edits: upper_storey_town_smoke green (170 checks); test_side_pieces 91, test_side_rows 6, test_side_listing 3 (frame_left 0, no ratchet rise), test_file_sizes green; captures 1703/22024 (storage/tmp/preview-mume3d-441/capture) show a low rim round the wall top. quick_gate: python 90 modules green; upper_storey_town_smoke red ONLY because the gate reads main's shipped bake (4.15 sides) - it goes green with the landing bake.
Next action: none after the landing bake (land.sh --gate --bake); the gate's upper_storey_town_smoke red on main's shipped bake is expected before it.
Blockers / unverified: handover_check refuses until the gate is green after the rebake.
