---
id: "MAPEDIT.907"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5c72c8af6074e9fd11b8eedc20505073"
requested_at: "2026-11-17T13:42:30Z"
closed: "2026-11-27"
---

# MAPEDIT.907 — south still has city wall blocking model entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "17235",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17235"
  },
  "created_at": "2026-11-17T13:42:30Z",
  "description": "south still has city wall blocking model entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5c72c8af6074e9fd11b8eedc20505073",
  "rooms": [
    {
      "authored": {
        "centre": [
          185,
          -61
        ],
        "frame": "space:village-square-of-dwaling",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:village-square-of-dwaling",
        "position": [
          185,
          -61,
          0
        ]
      },
      "key": "mume:12152538",
      "map_id": "17235",
      "mmapper_cell": [
        185,
        -61,
        0
      ],
      "name": "Courtyard of the Waterside Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:42:41.712Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch D4 2026-11-26: diagnosed, not fixed (stays open)

17235 south is the way to Rael's Alcove 114952, which the edge table puts in its own legend-home frame (drawn only as a door: the bake lays
17235's face alone, a kit wall with the dungeon kit's doorway), while found.json also lists 114952 among Dwaling's rooms, so the client draws a
turf hill (smial roof) over it south of the courtyard: the hill's front stands behind the bake's wall and doorway. The ring is not involved
(no ring piece at 17235). The fix is which frame 114952 belongs to (found/layout), not the side pass; decision 5 cannot act while the bake
does not know a model stands there. Pictures (side-step preview, off screen): <storage>/tmp/d4/shots-after (arch); before: <storage>/tmp/d4/shots-before.

## Batch D4b 2026-11-26 (fix/batch-d): fixed, staged at gate

The hill south of 17235 is not found.json's Dwaling (D4's guess) but Rael's Alcove's own legend-home house: LayoutPlacement.legend_house() stands the
town's house in the free cell across the way, and in the Shire MapRoof gives it turf, a hobbit-house model with its round door (LegendHouse). The
bake did not know that house is a model and laid 17235's face as a kit wall with the dungeon kit's doorway in front of it.
Decision 7 as written (114952 a room of Dwaling, no legend-home frame) would undo the user's own MAPEDIT.297 ("legendhome"), so the nearest thing that
keeps its intent was done, decided by Fable 2026-11-26 (Fable's premise was D4's diagnosis): the legend home stays; the edge bake marks a legend home's
way whose house is a hobbit hill or a model (`home.house` "model", Settlements.turf_house()), and the side pass holds the street's face "model"
(side_small.legend_house_face()): no kit wall, no doorway; the house's own round door is the way. Every such Shire legend home gets the same rule.
Picture (17235-side-south, play-south): the hobbit house with its round door stands at the courtyard's south edge, nothing before it.  Pictures (edges+sides preview, off screen, arch): <storage>/tmp/d4b/shots (9697: <storage>/tmp/d4b/shots2; 11492, 101802: <storage>/tmp/d4b/extra); D4's: <storage>/tmp/d4/shots-after.
