---
id: "MAPEDIT.1196"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2fb9b1669260945bbc37dafef65da532"
requested_at: "2026-11-25T22:44:41Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 00c6eb0c98165124 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Done", "day": "2026-12-25", "source": "tools/accept.py, 2026-12-25-0030.json", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# MAPEDIT.1196 — add this room to the western instance

## Request and captured context

```json
{
  "context": {
    "current_room": "6923",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6923"
  },
  "created_at": "2026-11-25T22:44:41Z",
  "description": "add this room to the western instance",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "2fb9b1669260945bbc37dafef65da532",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -77
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          341,
          -77,
          0.156521797180176
        ]
      },
      "key": "mume:7042586",
      "map_id": "6923",
      "mmapper_cell": [
        341,
        -71,
        0
      ],
      "name": "Dark Dip in the Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:44:46.488Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): tried (space:entrance-to-a-dreadful-cave plus 6923, front 5926 down): the space refits, the Very Steep Passage 119854 falls off its way down (exit no longer meets) and the front becomes a 0.31 stairwell; needs layout work, not simple. Not staged.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): left open: needs layout work, not a line (see the 11-27 handoff: adding 6923 to space:entrance-to-a-dreadful-cave refits the space and drops Very Steep Passage 119854's way down). (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: Is the western instance the Dreadful Cave's (space:entrance-to-a-dreadful-cave)?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Yes, this is the instance, west is the door, north also leads into the same instance through fall room

## Outcome 2026-12-21 (spec ready, not applied)

Both tickets name one instance, space:entrance-to-a-dreadful-cave. Spec tools/place_by_hand/mapedit_20261221_dark_dip.json on branch mapedit/1221-dark-dip adds 6923 to it, entered by 5926 down. Cells: 6923 (340,-71,0), 119854 (340,-70,0), 100838 (339,-71,-1), 116313 (339,-70,-1), 6919 (340,-70,-1), 6921 (338,-70,-1). By the Python layout every exit inside meets, except 6919 up's second target 6923 (its pair is 119854, FIX.926). The storey step lies across the stone door 6923 west / 100838 east. Not applied to the hand layer; the batch lead applies it. Unproved in Godot. Undo: drop the spec's space line and six room lines, and apply arrows.json again for 6923's old place. Visual acceptance: pending.
