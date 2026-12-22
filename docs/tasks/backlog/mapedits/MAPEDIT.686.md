---
id: "MAPEDIT.686"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "824859857b01f7b73972f6a73772a689"
requested_at: "2026-11-13T21:25:36Z"
closed: "2026-11-14"
---

# MAPEDIT.686 — this two room this and west are covered by canopy. Orcs can rest here away from the sun.

## Request and captured context

```json
{
  "context": {
    "current_room": "5183",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5183"
  },
  "created_at": "2026-11-13T21:25:36Z",
  "description": "this two room this and west are covered by canopy. Orcs can rest here away from the sun.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "824859857b01f7b73972f6a73772a689",
  "rooms": [
    {
      "authored": {
        "centre": [
          274.0,
          -82.0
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
          274.0,
          -82.0,
          0.91159987449646
        ]
      },
      "key": "mume:2846161",
      "map_id": "5183",
      "mmapper_cell": [
        274,
        -82,
        0
      ],
      "name": "Dark Clump of Trees"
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

## Outcome 2026-11-14 (batch 4 Old East Road, branch mapedit/batch4-east-road)

Fixed as far as the existing canopy goes (hand reading). Dark Clump of Trees 5183 and 5184 ("a canopy which blocks out all external light") now state `gloom` 0.45 in data/overlays/readings.json (hand entries mume:2846161 and mume:7814950): MapLighting dims the open sky under the crowns, the same canopy light as the dark woods, kept mild so the character stays clear (readability rule; Mirkwood is 0.85-0.95). The game's flags stay (DARK, NO_SUNDEATH: the shade orcs rest in). A drawn leaf roof over a ground room does not exist (the one canopy rule FIX.411 is for rooms up a tree): not done, would need code. Undo: drop the two entries from data/overlays/readings.json. Visual acceptance: pending (not looked at; light only).

## Outcome 2026-11-14 (branch fix/ground-canopy: the class, GroundCanopy)

The batch-4 `gloom` hand entries are replaced by a rule for the whole class. A ground room under a closed roof of tree crowns, outside Mirkwood and Dol Guldur, is now drawn under crowns. The rule is `GroundCanopy` (bake/ground/ground_canopy.gd), drawn by `CanopyWood` (src/runtime/rooms/canopy_wood.gd).
- Closed wood: FOREST/BRUSH whose words close the crowns over it (canopy, trees blocking out the sun/sky/light, sunlight cannot reach, branches meeting overhead, under the boughs), or flagged DARK and NO_SUNDEATH. The room's own trees stand 10-14 trunks, 9-13 tall, in the corners and across closed sides; 5 crowns hang over the walkable cross, undersides 7-9 up; gloom is 0.55 with DARK, 0.30 without; a few dead trees stand only where the words say gnarled/twisted/dead.
- Shaded wood: FOREST/BRUSH with NO_SUNDEATH only. 8-10 trunks 8-12 tall, 3 crowns over corners and closed sides, no gloom.
- Lone: FIELD/HILLS/ROAD whose words put it under trees. 1-3 big trees at closed sides (one, 14 tall, under "a big tree"), 2-3 crowns reaching in, roads kept clear, gloom 0.20/0.45.

Every tree and crown is drawn with the crowns' material (see-through when the camera looks down, solid in first person), so the character stays visible. No webs, eyes or Mirkwood trees. Rooms up a tree, indoors, under a roof or rock, bridges and rooms in frames are left out.

Scope and look were decided by Fable, 2026-11-14 (DARK alone is no canopy).

Counts on adra.xml: 812 closed, 504 shaded, 52 lone (1368 rooms). Before this, none of them had a canopy, because no code path drew one over a ground room. tests/ground_canopy_smoke.gd builds every room of the rule and holds each to crowns in the crowns' material, undersides 3+ over the ground, and trees in every wood.

Dark Clump of Trees 5183 and 5184 are closed woods (gloom 0.55, gnarled). Undo: revert the branch. The 4 hand `gloom` entries left data/overlays/readings.json.
