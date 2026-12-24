---
id: "MAPEDIT.1224"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e77ac88bb25e87d65e732f852b937f1b"
requested_at: "2026-11-25T23:44:39Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 bbf8e0f817f38c7d the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Done", "day": "2026-12-25", "source": "tools/accept.py, 2026-12-25-0030-2.json", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# MAPEDIT.1224 — this 3 rooms -> instance

## Request and captured context

```json
{
  "context": {
    "current_room": "7316",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7316"
  },
  "created_at": "2026-11-25T23:44:39Z",
  "description": "this 3 rooms -> instance",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "e77ac88bb25e87d65e732f852b937f1b",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -86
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
          395,
          -86,
          2.84476900100708
        ]
      },
      "key": "mume:9063911",
      "map_id": "7316",
      "mmapper_cell": [
        395,
        -86,
        0
      ],
      "name": "Inside the Dark Well"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:44:45.212Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: which 3 rooms (the well, the damp passage, and the foxhole space) and nested rule spaces unclear; needs the user. Not staged.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): left open. (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: Which three rooms make the instance at Inside the Dark Well 7316 (the well, the damp passage and the foxhole?), and should it be one instance with the foxhole's space or a new one? Note 2026-12-03 (ways trial of FIX.795, fix795-trial5 cave-rope-up): 7316 Inside the Dark Well is still drawn as a room of the open snowy land, not inside a well. The well's rope there was drawn as a slab, fixed in FIX.795 (a rope hangs from its opening, WayRules.HANGING). This ticket's question to the user is still open.

The user's words (tools/accept.py, 2026-12-08-2309.json):

> 7316, 7315, 7314

## Spec written, not applied 2026-12-21

7316, 7315 and 7314 one instance, space:inside-the-dark-well, entered down from 7318 (shaft); the foxhole's up leads out to 7291. space:a-small-foxhole-7314 rejected in its favour. Spec tools/place_by_hand/mapedit_20261221_dark_well.json on mapedit/1221-dark-well @ 2d558ef25b. NOT APPLIED: place_by_hand.py apply/check start Godot, held for the 0.3.0 release; layout_hand.json is unchanged. Owed: apply SPEC --force (it rejects a world-caves line), then check. Trial on a scratch layer with the Python layout, Godot probes stubbed: no lost line, no new warning, no other room changed. Visual acceptance: pending. Undo: drop both entries.
