---
id: "MAPEDIT.392"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "46baa05ca1f9d96185f8af57268788ae"
requested_at: "2026-11-07T01:00:10Z"
landed: "c808784a56b8 2026-12-15"
asked_user: "2026-12-16 c808784a56b8 aed5342f9719af9d the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.392 — east is small village, needs some proper handling

## Request and captured context

```json
{
  "context": {
    "current_room": "11995",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11995"
  },
  "created_at": "2026-11-07T01:00:10Z",
  "description": "east is small village, needs some proper handling",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "46baa05ca1f9d96185f8af57268788ae",
  "rooms": [
    {
      "authored": {
        "centre": [
          233,
          -156
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          233,
          -156,
          1.16168475151062
        ]
      },
      "key": "mume:2080924",
      "map_id": "11995",
      "mmapper_cell": [
        233,
        -156,
        0
      ],
      "name": "Trail past a Small Farmhouse"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:00:15.697Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the farm east of 11995 is a village instance with a second way in east from the Trail; village model wanted. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> This instance should take exactly one room. Possibly there are two instance or something. Render a model of a village with two entrances, or a house with two entrances, i don't know

Model request: `building:village-hamlet-two-entrances` (new or fits partly, P2) in docs/model-requests.md (2026-11-15)

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the farm instance (space:inside-a-small-barn: A Stone Farmhouse 12032, Inside a Small Barn 12030, Fields behind a Farmhouse 12031) is drawn in one cell: the free cell 234,-156, north of Fields by the Road 11993 (its front, the way north) and east of the Trail past a Small Farmhouse 11995 (its way east), so both ways meet the one drawing; the riverside hamlet model stands for the whole space and the Trail's way has no second model (look none) (tools/place_by_hand/hand_20261107_greyflood.json). Undo: drop the two portals and the space's model, icon and front, and put back the 11995 east portal's model and icon.
Left 2026-11-19: needs a model: a village or house with two entrances (building:village-hamlet-two-entrances, docs/model-requests.md). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> It is now an instance, got nice icon, but strange doors around it. They must go. Though, the instance lacks properly drawn doors or exits or gates, needs to be redone

Capture rooms: 11995

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_greyflood.json; BUT stage_note: acceptance 2026-11-20: broken, see the record
- the branch field was: mapedit/pack-1119
