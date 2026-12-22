---
id: "MAPEDIT.235"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "09551089bd340845f7d07f250fa64b03"
requested_at: "2026-10-31T14:47:56Z"
superseded_by: "FIX.795"
closed: "2026-12-12"
---

# MAPEDIT.235 — my read or this room and rooms W W S is that the climb always leads up a bit and then you jump down 

## Request and captured context

```json
{
  "context": {
    "current_room": "113715",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113715"
  },
  "created_at": "2026-10-31T14:47:56Z",
  "description": "my read or this room and rooms W W S is that the climb always leads up a bit and then you jump down into the room 113711",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "09551089bd340845f7d07f250fa64b03",
  "rooms": [
    {
      "authored": {
        "centre": [
          82.0,
          -46.0
        ],
        "frame": "space:rat-s-nest",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rat-s-nest",
        "position": [
          82.0,
          -46.0,
          0.0
        ]
      },
      "key": "fp:c73fece5f8ef",
      "map_id": "113715",
      "mmapper_cell": [
        82,
        -46,
        0
      ],
      "name": "Underground Tunnel"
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

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): the climb is each room's own `elevation` in the Rat's Nest miniature (height statements cannot reach these rooms): Disused Cellar 113714 0, Underground Tunnel 113715 +0.8, 113716 +1.6, Collapsed Tunnel 113717 +2.4, and Storage Cellar 113711 0, so W W S always lead up a bit and the east way from 113717 into 113711 drops 2.4 (read back by geo query: the five values are applied, origin hand). Left: how the bake and the drawn ways take the steps (path, steps or a ladder at the drop) is seen only after a bake. Spec: hand_20261107_e2_harlond.json (`fields` elevation). Undo: drop those five lines. Visual acceptance: pending.

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. HS.95-98: the tunnel climbs 113714-113717 in steps of 0.8, and 113717 at least 2 over 113711 (the jump down); show after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Correction: HS.95-98 taken out again: the tunnel rooms are rooms of the rat-s-nest miniature, which the bake gives no floors (the gate read them as nan), so height statements cannot raise them. The climbs need the miniature's own storeys or layout instead. Open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Epic: FEAT.272 (exits down and up), 2026-11-17

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Moved out of the pack: done 2026-11-07 (hand_20261107_e2_harlond.json, the tunnel rooms' own `elevation` steps 0, 0.8, 1.6, 2.4 and the drop into 113711); waits for a bake's look, nothing left to hand-edit.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Well, the drop right now is like 0.5m It should be some 3 meters

Capture rooms: 113715

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_e2_harlond.json; BUT stage_note: acceptance 2026-11-20: broken, see the record
- the branch field was: mapedit/pack-1119

## Superseded 2026-12-11 by FIX.795

The way up or down in room 113715 (climb up then jump down) is a case FIX.795 lists (landed 2026-12-10, one record per way decided once in the bake). Recheck this room in FIX.795's shots; reopen with that evidence if it still fails. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.795.
