---
id: "MAPEDIT.119"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.119"
owner: "unassigned"
request_id: "97ab122c600d3ed0747dad0493a249fa"
requested_at: "2026-10-25T21:32:39Z"
closed: "2026-10-29"
---

# MAPEDIT.119 — I just realized that this little sub-zone or miniature actually fits in the space 1w of the upper ro

## Closing evidence

Superseded by MAPEDIT.137 (2026-10-26); 7841-in-the-hole kept there. 35d206b6b took out MAPEDIT.119's miniature lines and deleted mapedit119_burned_forest.json, and MAPEDIT.137 "Supersedes MAPEDIT.119's miniature placement", so the look this record asked for is of a miniature that is gone. Triage 2026-10-29 (critic-tickets D1-2 = TR-9).

## Request and captured context

```json
{
  "context": {
    "current_room": "7840",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7840"
  },
  "created_at": "2026-10-25T21:32:39Z",
  "description": "I just realized that this little sub-zone or miniature actually fits in the space 1w of the upper room. The room 1d from this goes 1 west and the rest is 3 x 3 block, which fits into the open slot",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "97ab122c600d3ed0747dad0493a249fa",
  "rooms": [
    {
      "authored": {
        "centre": [
          424.0,
          -71.0
        ],
        "frame": "space:burned-forest",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:burned-forest",
        "position": [
          424.0,
          -71.0,
          0.0
        ]
      },
      "key": "mume:2650541",
      "map_id": "7840",
      "mmapper_cell": [
        424,
        -71,
        0
      ],
      "name": "Burned Forest"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: authored 2026-10-26, branch `claude/mapedit-119-move-4b33be`; visual
acceptance pending (needs a bake for the land under it).

- **Reading**: "this" is 7840 (the viewed room); the room 1 down from it, Under the Burned Forest (7841), goes 1 west
  of 7840, into the empty cell of Pandora's block (423,-71; it stood 1 south at 424,-72), so the 9 rooms are a whole
  3x3. The upper room is A Way through the Burned Forest (7832, MMapper 426,-61); the free space 1 west of it is the
  one world cell 425,-61.
- **Edit** (spec `tools/place_by_hand/mapedit119_burned_forest.json`, applied with `--force`: both entries were
  Pandora's untagged lines): `space:burned-forest` is a hand `miniature` with its Portal at 425,-61 size 1x1 (a third
  of a cell a room, unrotated, 7840 in the south-east corner against 7832's west side); 7841's `local` at 423,-71,
  its height (-4.6) and climb kept. Was a rule "stair" instance drawn in its own window.
- **Doubtful choices**: (1) not full size: no free 3x3 of world cells is west of 7832 (Dangerous Cliff 7830 and
  Falling... 7831 stand at 424,-59/-60), so a miniature in the one cell. (2) The front is `7832 west`, a side with no
  exit: the only way in is 7832 down, and `MapLayout.miniature_space()` does not realise a miniature entered by a way
  up or down; a miniature places no door model (`SpaceEntries.place_side_doors()`), so nothing is drawn there.
- **Exits** (arrow census before/after, `~/mume/storage/tmp/mapedit119/dump_{before,after}.json` on arch): the
  place's ways 17 touching + 2 window-jump crossings (7832 down / 7840 up), 0 arrows -> 19 touching, 0 crossings,
  0 arrows; map total 298 -> 298. Every way meets its room on the side it names (north rows north). The probe
  (`place_by_hand.py check`) still says "do not meet" for the up/down pairs 7832-7840 and 7840-7841: they stand side
  by side, not over and under, as before (Pandora's "runs along the ground").
- **Captures** (arch, off screen): `~/mume/storage/tmp/mapedit119/{before,after}/{7832,7840}-{play,wide}.png`; after
  7832-play is black (first shot of the run, 304 draw calls), the other three draw. The block stands in the land
  beside 7832, the land not yet shaped for it.
- **Bake / found**: needs the bake to show the ground under it; found.json may need a refresh (the space's front and
  display changed; the rule space `patch:mume:4862538` still says stair).
- **Gate** (arch, 2026-10-26, 751d8c003): `tools/quick_gate.sh hand_edits_hold_smoke space_model_smoke
  space_portals_smoke local_spaces_synthetic_smoke layout_order_smoke clashes_smoke found_stale_smoke found_fresh_smoke
  lost_places_smoke overlay_provenance_smoke overlay_keys_smoke`: 12 of 13; `found_fresh_smoke` fails only as found.json
  was made from the layers before this edit (layers' hash 39699ff6c581, found's 4ee2138149e7): it passes after the
  found refresh, which the found.json writer runs.
- **Undo**: drop the two lines tagged `(tools/place_by_hand.py, mapedit119-burned-forest)` from
  `data/overlays/layout_hand.json` and put back Pandora's: space front `mume:4862538 down`, no display/portals;
  7841 `local.at` [424, -72, 0] (the original lines are in the parent commit).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by MAPEDIT.137 (2026-10-26); 35d206b6b took its miniature lines out
