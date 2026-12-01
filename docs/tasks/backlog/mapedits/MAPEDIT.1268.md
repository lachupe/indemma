---
id: "MAPEDIT.1268"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "480286669cb01054f88145a584e36f34"
requested_at: "2026-11-28T00:37:01Z"
stage: "shots"
branch: "mapedit/rework-1130@43b159d8d"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1268 — this 3 rooms, move them next (up of) the actual room 1d. This all should still be one instance, righ

## Request and captured context

```json
{
  "context": {
    "current_room": "119136",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119136"
  },
  "created_at": "2026-11-28T00:37:01Z",
  "description": "this 3 rooms, move them next (up of) the actual room 1d. This all should still be one instance, right?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "480286669cb01054f88145a584e36f34",
  "rooms": [
    {
      "authored": {
        "centre": [
          369,
          -133
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          369,
          -133,
          -1
        ]
      },
      "key": "mume:3247717",
      "map_id": "119136",
      "mmapper_cell": [
        378,
        -135,
        0
      ],
      "name": "Stone Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:37:09.223Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/troll-caves-1129, spec tools/place_by_hand/mapedit_1129_troll_caves.json (one spec for the batch; not applied to layout_hand.json on the branch: its lines take over 2026-11-24 lines of abr-troll-caverns, so the integrator applies it with --force). No bake: shows after the coordinator's landing bake. Done. Stone Staircase 119136, Branching Tunnel 119135 and Befouled Chamber 119134 moved from (369,-133..-135) to (380,-135..-137), still in the Troll Caves instance: Stone Staircase stands straight over its way down 119141, and Branching Tunnel now straight under its way up, Sloped Tunnel 119137. Side effect to look at: Befouled Chamber's crack up to Guano-filled Cavern 119133 (369,-135, not moved) was stacked and is now a far stair. Undo: drop the line(s) from the spec and apply again. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/troll-caves-1129@f8cf87f2d, spec tools/place_by_hand/mapedit_1129_troll_caves.json, applied by the integrator with --force (takes 2026-11-24 abr-troll-caverns lines); space_dump --all over the spec's lines --against the base moves only the 11 batch rooms (0 stale, 0 warnings, no clash); tests/test_specs_apply.py and tests/test_hand_layers.py OK; waits for the coordinator's landing bake.

## Verification 2026-11-30: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Stone Staircase 119136 and its rooms moved, but the cave floor that surrounded them is gone: the built rooms float over the dark with no rock around the west and south.

Look at: Orbit over 119136: the cave around the staircase.

Pictures:
- <storage>/tmp/shots-s1129q/cmp/me-119136.png

Handoff (2026-11-30 rework, laptop): mapedit/rework-1130@43b159d8d. Cause: Stone Staircase 119136, Branching Tunnel 119135 and Befouled Chamber 119134 are built rooms (kit dwarven_ruined; bake/cave_shell/rooms.py owner_of()), and after the move no cave room stands beside them on storey -1; the shell's rock reaches only points nearer a shell room than any other room (bake/frame_land.py shell_rock(), over all storeys), and the rooms round them are built (119141-119143 below) or stacked straight over them (119137, a tie), so only the dark instance surround stood round them. The move kept them in the Troll Caves space and left no stale footprint (space_dump: 0 stale). Fix: their words are rock ("a natural opening in the rock", "floor and walls are smooth and polished", "The rock of this chamber is oddly smooth"), so data/cave_shell_pilot.json finish takes them (119136 rough, 119135 and 119134 finished; evidence in finish_why): the shell draws them with its rock round them. Look after the landing bake: me-119136:119136:orbit:200:1.0:45; also check the storey under them round 119141 (the shell plane is shared by storeys). Undo: drop the three ids from finish and finish_why.
