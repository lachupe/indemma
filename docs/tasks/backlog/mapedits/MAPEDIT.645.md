---
id: "MAPEDIT.645"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "52efe6093c9b94bbad4502439a2d69fc"
requested_at: "2026-11-13T20:33:17Z"
closed: "2026-12-12"
---

# MAPEDIT.645 — The char is underwater in this room, somehow

## Request and captured context

```json
{
  "context": {
    "current_room": "3486",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3486"
  },
  "created_at": "2026-11-13T20:33:17Z",
  "description": "The char is underwater in this room, somehow",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "52efe6093c9b94bbad4502439a2d69fc",
  "rooms": [
    {
      "authored": {
        "centre": [
          228.0,
          -65.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          228.0,
          -65.0,
          0.0156086962670088
        ]
      },
      "key": "mume:1508432",
      "map_id": "3486",
      "mmapper_cell": [
        228,
        -65,
        0
      ],
      "name": "Mouth of Gully"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-14 (FIX.497, branch fix/497-waded-shallows)

Fixed as a class at the bake (needs the release bake): a SHALLOW room's bed is never deeper than SHALLOW's channel (0.7 under its water),
whatever channel carved it. This room stood 1.6 under the water at its middle and arrival spots (a canyon's or a river's depth). Map-wide
147 SHALLOW rooms were over wading depth (tools/walk_depth.py); tests/test_walk_depth_ratchet.py holds the count. Visual acceptance: the user's.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> Actually, i dont think there should be water at all, in the first place

## Outcome (redo) 2026-11-14 (branch mapedit/accept-redo-arch)

Not fixed, back: the room's terrain in the map is SHALLOW, and nothing in the hand layers can say a room has no water (no terrain override: the bake's water, marsh share and channels, and the client's look all key on the map's terrain; marsh.py's lowest share, "no water" words, still leaves 0.04). A dry Mouth of Gully needs a small feature: a hand field saying the room is drawn as land (say `drawn_terrain` FIELD or BRUSH, read by bake/water_bake.py, marsh.py, planes_faces.py and the client's terrain look alike, with a contract test that the two agree). Proposed as a ticket; FIX.497 (wading depth) stays as it is.

## Triage 2026-11-30

Verdict c (failed verification, still open): FIX.497 made the shallow wading depth (85b11ae96, 156c75ea6), but the user then said there should be no water at all; redo outcome 2026-11-14: needs a small feature (a drawn-terrain field read by bake and client). Owner: other: water/marsh (drawn terrain feature). Table: docs/tasks/triage-stale-1130.md.

## The user's verdict (2026-12-12)

> "Should be done"

Closed as done.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: 'Does it read as water? Reread the description, if it say water. close'. Reread: 3486's words (a gully's mouth in the scarp, the trail between it and the marsh to the south, a frog) name no water in the room; the map's SHALLOW terrain is the only water. The user's call is to close; no drawn-as-land feature is built. The wading depth (FIX.497) stays.
