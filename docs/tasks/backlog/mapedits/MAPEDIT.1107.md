---
id: "MAPEDIT.1107"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dca7708048563210cca772a40a74de20"
requested_at: "2026-11-20T00:08:08Z"
stage: "user"
branch: "fix/guardpost-and-116725"
---

# MAPEDIT.1107 — i guess i got to give up. The miniature is not working. Move everything into either fornost instance

## Request and captured context

```json
{
  "context": {
    "current_room": "116756",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116756"
  },
  "created_at": "2026-11-20T00:08:08Z",
  "description": "i guess i got to give up. The miniature is not working. Move everything into either fornost instance or its own. I dont know. Everything up to this room. Room 1n may take its place",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dca7708048563210cca772a40a74de20",
  "rooms": [
    {
      "authored": {
        "centre": [
          203,
          -6
        ],
        "frame": "space:a-space-in-fornost-1",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          216,
          -27,
          2.51697826385498
        ]
      },
      "key": "mume:6879150",
      "map_id": "116756",
      "mmapper_cell": [
        203,
        -6,
        0
      ],
      "name": "Field under Grey Peaks"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:08:13.682Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-28, the user: "Miniature is too small here."; closes FIX.370): the ruins west of Fornost's palisade
(`space:a-space-in-fornost-1`, 52 rooms) are an instance of their own, with the four rooms of the two cellars under them
(Empty Basement 3982 + Hidden Room 3981, Entrance to the Black Dagger Guild 3946 + Guild 3945; dead ends, formerly rooms
of Fornost Erain): 56 rooms in the ruins, Fornost Erain 4 fewer. Open entrance from the west (116704 east to 116769);
the Old Castle stays its own instance, entered from 3985 east and from outside; palisade gate 3933 east to 3902 is a way
between two instances. Spec `tools/place_by_hand/mapedit_1107_fornost_west.json` (applied with --force over the arrows
tool's older entry, whose `space:map:3933` entry is dropped from `tools/place_by_hand/arrows.json`); the plate-level land
hold LH.7 (`data/overlays/land_hand.json`, the hollow between the castle hill and the miniature's plate) is removed;
`tests/big_places_smoke.gd` asserts the instance. Decision: ADR 0147 (ruined Dunedain/Numenorean walls everywhere, no
town-house roofs, wattle fences or bush rows; outside icon on cells (216,-27) and (216,-28)).
Step 1 only: the outside icon and the ruined-wall look are the next steps; `data/overlays/found.json` needs a refresh for
the four moved rooms (3982, 3981, 3946, 3945); no bake run.
Undo: drop the spec's two space entries and re-apply, restore the `space:map:3933` entry of arrows.json (git history),
put the four keys back in Fornost Erain's rooms, restore LH.7 and apply arrows.json and the spec again.
Visual acceptance: pending.

## Package s1128d failure, 2026-11-28 (Cities Icons)

The package re-applied tools/place_by_hand/arrows.json (changed here: the A077 entry dropped) and stopped at
`room map:10348 is read in space:in-a-bear-s-den-10348, not the world`. Three of that spec's room lines are older than the
cave specs that later made their rooms instances (tools/place_by_hand/world_caves.json and others): map:10348 (A009 squash,
now in-a-bear-s-den-10348), map:112269 (now small-sodden-cavern-112269), map:16173 (now a-wide-cave-16173). Those lines are
dropped from arrows.json; the later specs own those rooms. A real re-apply of the cleaned arrows.json on this branch leaves
data/overlays/layout_hand.json byte-identical. Undo: restore the three lines from git (4edd76029).

## Step 2, the outside icons (2026-11-28, Cities Icons, branch feat/fornost-icons)

Outcome (the user, 2026-11-28: "old castle is in western room, close to the fornost city, but not inside"; ADR 0155): two hand rows in
data/overlays/gems_hand.json, built from parts, both fronts west.
- `gem.fornost-old-castle` (space:the-old-castle) on the hill cell (217,-28): the new gate wall (fr1128_old_castle_gate at 0.9) across the
  front, the dike dug 2.5 under the bed before it (row `ditch`, bake/socket_fit.py ditch_part(): new, the world land's counterpart of
  frame_land.lay_bridge_dikes(), which digs only inside a frame) with an installed plank deck (single_rope_bridge_mossy at 2.4) on the
  arch's line, the citadel tower (fr1128_citadel_tower at 0.55, 13 m) in the north-east corner, the numenorean-ashlar curtain on the other
  sides (0.4 ruined); bed 15 m at level 20, LH.6's height. The space's own watchtower model stays its fallback.
- `gem.fornost-ruins` (space:a-space-in-fornost-1) on (216,-27) and (216,-28): city wall on the west and north faces with the north-west
  corner, the breach (fr1128_wall_breach), the open way in from 116704 east (exit table entry, `at` 8, opening, leaf none), three roofless
  houses (fr1128_house_roofless at 0.8), fallen blocks; bed 11 m wide, offset 1.5 west, at its way's floor.
- `gem.fornost-town` lost its citadel part. Four models installed (data/props/meshy_kits/fornost-ruins-1128.json; store pushed).
- Code: bake/curtain_walls.py `bare` corners (and GemSchema.curtain_fault()); the `ditch` row key (socket_bed.resolve()/lay() carry it,
  socket_fit.hold_beds() digs it, held_box() keeps post() off it; hand_layers and GemSchema.ditch_fault()).
Land (unverified until the coordinator's bake): the tilted grey pad and the castle's floating plate were the spaces' own outside drawing
(the castle's draped watchtower footprint, the ruins' portal ground); a drawn gem front stands none (LocalSpaceRoot, GemStand.fronts()).
The castle's bed is the hill top at the summit's height, so no plate floats. The gully lay where the ruins' old ground met the hill at
x 216.25 (s1128f land: 13.0 at 216.0, 10.9 at 216.25, 18.0 at 216.5); the ruins' bed now ends at 216.25 and the summit's flank rises from it.
The hill's south face gets the walked approach from 116642 (15.5) to the castle's south side (20): a slope, not a plate.
Open: the west face (ruins 10 to castle 20 over about 5 units) stays a steep face, as 3934 has it ("the castle that lies on the cliff
that towers above you to the west"); nothing seen until the bake.
Undo: drop the two rows, put the citadel part back in gem.fornost-town (its reason says how), revert the catalogue and its pieces.
Entrances for the inside job: 3985 east -> 3986 is the Old Castle instance's own drawbridge (bridges.json drawbridge, frame_land dikes),
not drawn by the outside icon.

## Verdict on the s1128h pictures (2026-11-28, Cities Icons; storage/tmp/shots-fornost-1128/a and b)

FAIL: back to fixing. What is right: the Old Castle stands on its own hill west of the town, its tower reads from 116704
and 116642; no gully west of the hill; no grey pad; the town lost its citadel and its south gate (3373) is a proper arched
double gate between two round towers; no orange stand-in box (the orange-brown dome left of the label in the wide views is
land: the hill of Hilltop above a Pine Forest 116725 (216,-26), its south side cut to a bare earth face by the ruins' bed).
What is wrong:
- The castle hill (LH.6) is a flat-topped block with sheer faces: its west face drops as a vertical wall into the ruins
  (116642-play, 116704-eyes90), and its east face stands as a raw earth wall right beside the town gate (3373-eyes0).
- One clean unweathered square block in the ruins (116704-eyes90, left of the street): the wall kit's corner piece at the
  ruins' NE corner; every corner of the ruins row should be `bare` or ruined.
- 116725's earth face north of the ruins (orange in every wide view): the ruins' bed must ease into that hill, not cut it.
- The castle's west gate wall and its plank deck are seen in no picture: a view from the ruins' east edge (3985) looking
  east is needed.
- Inside the ruins instance (the inside job, not started): 3986 On the Castle's Drawbridge draws a hip-roofed cottage and a
  plank bridge in an empty frame ringed by orange storey faces (3986-wide, 3986-eyes0); 3985 shows a timber-framed Bree house
  (3985-eyes0). These are the ruined-castle overhaul's scope.

## Verdict on the s1128l pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128l)

FAIL, back to fixing (one point). Fixed: no clean block in the ruins (fornost/116704-eyes90: ruined walls and roofless
houses only), the castle on its granite rock. Still wrong: the hill of Hilltop above a Pine Forest 116725, north of the
ruins, keeps its bare orange earth face toward the ruins in every wide view and in fornost/116704-eyes90 (left). Shortening
the ruins did not free it: its plate's rim is about 2 units, the gap passes the grade (FIX.688 does not own it), and face_kinds
paints it the dry hills' sandstone. Next: ease or own that face (a land_hand ease for 116725's south side, or the sandstone rule
for a hill room's side over a gem bed). Not seen: the castle's west gate; fornost/3985-eyes90 is inside the ruins instance
(its gate pillars and a timber Bree house: the inside job).

## Verdict on the s1128m pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128m/cities)

PASS, to the user. Fixed: the hill of Hilltop above a Pine Forest 116725 no longer shows a bare orange earth face toward the ruins (cities/116704-eyes0 and -eyes90: sand slope, pines, boulders); the Old Castle on its granite rock about half way up over the town (116704-eyes90, 116642-eyes90). The dark face at the right of 116704-eyes90 is a near tree trunk, not a cliff. Not seen: the castle's west gate orbit (not needed for this ticket). Open, separate: the ruins' inside job.
