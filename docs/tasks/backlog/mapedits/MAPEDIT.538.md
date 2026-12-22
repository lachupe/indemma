---
id: "MAPEDIT.538"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dcd89b4f2b539e2b9a1351a5c337b19d"
requested_at: "2026-11-09T22:54:30Z"
closed: "2026-12-12"
---

# MAPEDIT.538 — this whole layer rooms 13325, 13326 13327 13328 13333 13332 13331. This rooms fit well surrounding t

## Request and captured context

```json
{
  "context": {
    "current_room": "13304",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13304"
  },
  "created_at": "2026-11-09T22:54:30Z",
  "description": "this whole layer rooms 13325, 13326 13327 13328 13333 13332 13331. This rooms fit well surrounding the shaft. Like 13326 fits well U W of room 13304. the rest follows geometry",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dcd89b4f2b539e2b9a1351a5c337b19d",
  "rooms": [
    {
      "authored": {
        "centre": [
          295.0,
          -194.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          295.0,
          -194.0,
          0.0
        ]
      },
      "key": "mume:16413718",
      "map_id": "13304",
      "mmapper_cell": [
        295,
        -194,
        0
      ],
      "name": "Remains of the City Steps"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B2 2026-11-10, spec `tools/place_by_hand/hand_20261110_b2_ost_in_edhil.json`, branch mapedit/ost-in-edhil-b2; plan storage-notes/followup/B2-layout-plan.md with the coordinator's changes): the upper plaza (13325, 13326, 13327, 13328, 13333, 13332, 13331 and the Dismantled Shop 13330) moved +5,0 as one piece on s1 round the shaft (13329 at 293,-194): 13326 at 294,-194 up and one west of the City Steps 13304; 13328 straight over the Grocery 13307, 13332 over the Emporium 13313, 13330 over the Remiss Armoury 13318, so those three ways up stand in place. Choice ("the rest follows geometry"): three of the four ways down already said +5 in MMapper's drawing; 13330 is not in the list but sits between 13331 and 13325, so it moves too. The rules' house space:remiss-armoury (13318, 13330) is rejected so both are the city's (FIX.78), 13318 at its MMapper cell 293,-193 s0. The storey is drawn with the streets under it (FIX.436).
Undo: drop the rooms' lines (and spaces) named here from the spec and apply again, or take the lines tagged hand-20261110-b2-ost-in-edhil out of data/overlays/layout_hand.json.
Visual acceptance: pending (the user's look after the landing).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> Yes, but west is not some rooms without ground. Place some fake houses here

## Outcome 2026-11-15 (me1115c, branch mapedit/me1115c): not fixed, needs code

The user's acceptance ("west is not some rooms without ground. Place some fake houses here") asks for filler houses under the upper plaza's western cells (the empty cells under 13331/13332/13333 on s1). The hand layers have no roomless building entry: props and house models hang on a room, the rules' houses come from spaces of rooms. This is the same blocker as MAPEDIT.580 (filler houses west of 13303) and FEAT.278 (the rule-driven City holes). No data edit made; stage stays fixing. Next: when FEAT.278's hand-filler entry type exists, the cells under the plaza's west column (x 292, y -193..-195, s0) are data lines. Undo: nothing changed.

Capture rooms: 13304, 13325, 13326

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> West of 13304 still open ground; no filler houses visible (fix note says not fixed)

Look at: 13331/13332/13333 west column, west and overview

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.538/13304-play-west.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.538/13304-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.538/13304-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Outcome 2026-11-15 not fixed: needs filler houses for roomless cells (same blocker as MAPEDIT.580 and FEAT.278, both open); verified 2026-11-27 failed: west of 13304 still open ground. Owner: cities (filler buildings, FEAT.278). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
