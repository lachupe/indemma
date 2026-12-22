---
id: "MAPEDIT.1218"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6cb6ee7ed4ec325df57153120bd98e7e"
requested_at: "2026-11-25T23:30:28Z"
closed: "2026-11-28"
---

# MAPEDIT.1218 — here the cave also tears at contact with the hewn hall

## Request and captured context

```json
{
  "context": {
    "current_room": "109770",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109770"
  },
  "created_at": "2026-11-25T23:30:28Z",
  "description": "here the cave also tears at contact with the hewn hall",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "6cb6ee7ed4ec325df57153120bd98e7e",
  "rooms": [
    {
      "authored": {
        "centre": [
          355,
          -11
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -4
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          355,
          -11,
          -4
        ]
      },
      "key": "mume:10423891",
      "map_id": "109770",
      "mmapper_cell": [
        360,
        -7,
        0
      ],
      "name": "Hewn Halls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:30:34.038Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Handoff / resume

2026-11-28 (fix/shell-way-openings, stage gate): the shell's wall stood across ways leaving it. Cause: a built room is rock last in the
field (`max(d, -rect)`), so the hollow of a way into it tapers to 0 exactly at the room's side and the outline, hence the wall band, runs
along that side straight across the way; the wall's lean and bumps then put its foot 0.1-0.4 into the cave (and bumps up to 0.6 into the
built room: in_built). A way out's flat end (STUB_PAST past the side) leaned over the way's last stretch the same way. Fix, one rule for
all ways (bake/cave_shell/field.py openings()/way_end(), mesh.py walls()): along a side a way crosses into a built room beside it the band
(low, high, rim) is left out, the room's own door and kit walls standing there; a way out's flat end stands upright; no wall point stands
inside a built room (off_built_push()). The census exempts the band's ends at an opening through the same openings(). Rule test:
tests/test_cave_shell.py test_no_wall_stands_across_a_way_leaving_the_shell (red on main, green here). Dry check (shell stage alone on
all 602 frames into scratch, census on it; data/world untouched): ways into built rooms uncut 388/540 -> 3/540, ways out 162/467 ->
8/467, way_uncut 485 -> 28 rooms (20 of them shell-to-shell, unchanged), in_built 61 -> 2, open_edge 389 -> 381. 109768 -> 109770 now
clear; 110035 keeps its vine-veil patch seam (open_edge, 6 seams 0.8: not this mechanism). Left: Moria 38017/37366 in_built, 37785,
37914, 37391, a few hidden-way patches and void ways. Needs a world bake (stale from planes).

2026-11-28 (fix/shell-cut-ends, stage gate): the verifier's black holes beside the way into 109770. Cause: the built room draws no side
where a way from the shell crosses into it (the edge is the shell's gap in the cave's frame, side_pieces.gd shell_gap()), and the shell
drew only the band facing the cave: the rock between the way's hollow and the rest of that side had no face toward the room, the cut
wall's ends leaned back into the cave (and their smoothed corner showed its back), the massif's wandering edge rolled the cap down at the
side, and the cave floor's foot rise stood 0.7 over the room's floor with nothing under its edge. Fix, one rule for every opening
(bake/cave_shell/mesh.py, field.py opening_rows()/inward()): a jamb, the rock's flat face along the side wherever the rock meets it, from
under the floor to the cap, facing the room, carried on behind the wall's cut end (jambs(), jamb_runs()); the cut ends stand upright on the
side (upright_by_opening()); the rock stands whole along the side (massif()); the ground comes level with the room's floor over 2 units
(floor_field()); the rim narrows to stay out of the room (rim_off_built()). Hidden ways into built rooms get the full-side jamb in the
tiles and the beside-the-way jamb in their patch. Detector: tools/cave_shell_census.py class cut_end_gap (sight lines out of the built
room across the side, level and from above: the first shell face shows its back, or none and no hollow behind = the void); synthetic test
tests/test_cave_shell_census.py, rule test tests/test_cave_shell.py test_no_void_shows_from_a_built_room_beside_the_ways_opening (red on
main). Dry check (shell stage alone, all 602 frames, into scratch; census on it): cut_end_gap 415 -> 79 rooms (109768 flagged before,
clear after), open_edge 381 -> 375, way_uncut 28 -> 27 (built ways uncut 3 -> 2), in_built 2 -> 3 (Moria 37400, 1 triangle),
no_hollow 0 -> 0; space:well-in-the-cavern in no class. Left: 79 rooms (Moria, Goblin-town, Dunland ...) for a follow-up look.

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The wall band across the 109768->109770 way is gone (109770-play-north: the cave floor runs cleanly up to the hall's open side). But 109770-play-south shows jagged black holes into the void at that same seam, on both sides of the way beside the two pillars, where the cut shell ends meet the hall. The cave still tears at contact with the hewn hall. The hall's floor, pillars and walls (109770-close) are fine.

Look at: 109770 from inside the hall looking north at the cave seam, low angle, at the ends of the cut wall band beside the way pillars

Pictures:
- <storage>/tmp/shots-s1128a/MAPEDIT.1218/109770-play-north.png
- <storage>/tmp/shots-s1128a/MAPEDIT.1218/109770-play-south.png
- <storage>/tmp/shots-s1128a/MAPEDIT.1218/109770-overview.png
- <storage>/tmp/shots-s1128a/MAPEDIT.1218/109770-close.png
