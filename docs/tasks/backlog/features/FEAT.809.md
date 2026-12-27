---
id: "FEAT.809"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Remove no-ride signs from house doors"
requests: ["8eb27987ec76f50be3adc5beb8f140d9"]
verification: {"scenario": "No no-ride sign stands at a way into a house; signs elsewhere and the exit words stay", "visual": "Room 9548 seen from the reported camera has no no-ride sign before its house"}
topic_plan: "self"
fast_check: "sign_kit_smoke: no no-ride sign at a way into a house, one at a cave, the exit words keep noride"
deep_check: "house_marks_smoke: no way with a drawn house on the whole map has the no-ride sign"
stage: "handed-over"
branch: "feat/no-ride-signs-1227@454e68162d"
worktree: "keen-hopper-39de02"
stage_note: "Ready for Live session bugs to join into integration/client-fixes-1227; no bake. Red without the change: sign_kit_smoke and house_marks_smoke (40 drawn-house ways had the sign, 9548 north among them). Green with it: sign_kit_smoke, house_marks_smoke, death_post_smoke, exit_marks_smoke, architecture_smoke. Not run: test_fact_owners, test_folder_split, test_tools_conventions (arch frozen for nb3; facts.py check is clean), and no picture of 9548 yet."
assignment: {"session": "8d520b56-bd93-4b5e-953f-3c31d6c8b321", "name": "Remove no-ride signs from house doors", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "keen-hopper-39de02", "branch": "feat/no-ride-signs-1227@454e68162d", "started": "2026-12-27T13:51:39Z"}
implementers: ["8d520b56-bd93-4b5e-953f-3c31d6c8b321", "No-ride signs at houses", "Remove no-ride signs from house doors"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "454e68162d0e", "verdict": "land", "check": ["sign_kit_smoke", "house_marks_smoke"], "remaining": "Picture check of room 9548 from the reported camera; test_fact_owners, test_folder_split, test_tools_conventions deferred while arch is frozen", "source": "<storage>/reviews-1227/review-no-ride-809.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FEAT.809 — Remove no-ride signs from house doors

## Goal and scope

Remove no-ride signs from house doors.

## Covers

### Inside the Settlement Walls (9548)

> Lets NOT put the no-ride sign in front of every house that is noride. Lets better keep the doors normal sized and for RIDEABLE doors, make them obviously bigger. For now, just remove no-rides away from infront of every house

8eb27987ec76f50be3adc5beb8f140d9 · <keep>/finds/request-pictures/8eb27987ec76f50be3adc5beb8f140d9.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "9548",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9548"
  },
  "created_at": "2026-12-27T00:29:36Z",
  "description": "Lets NOT put the no-ride sign in front of every house that is noride. Lets better keep the doors normal sized and for RIDEABLE doors, make them obviously bigger. For now, just remove no-rides away from infront of every house",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 237316,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 21.3,
      "looking_down_degrees": 1.1,
      "position": [
        7808,
        1.55,
        480
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "8eb27987ec76f50be3adc5beb8f140d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          514,
          -65
        ],
        "frame": "space:homestead-road",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:homestead-road",
        "position": [
          514,
          -65,
          0
        ]
      },
      "key": "mume:4451917",
      "map_id": "9548",
      "mmapper_cell": [
        514,
        -65,
        0
      ],
      "name": "Inside the Settlement Walls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:29:42.872Z"
  }
}
```

## Acceptance

- No no-ride sign stands at a way into a house, anywhere on the map and in every direction: a house is a room that stands
  in a building, or a place whose way in is drawn as a house, hut, tower, dark tower, chapel or legend's home.
- A no-ride sign at any other way (a forest, a river, a cave, a tunnel) stands as before, and so do a house way's other
  signs (climb, fall, damage, no flee, sundeath, no portal).
- The exit list and the tooltip still say `noride` for a way into a house, and riding there is still warned of.
- Not in this ticket: bigger doors for rideable houses. The user named it as the later step.

This changes answer 4 of FEAT.11 (2026-10-17: a no-ride sign at every such exit) for houses only.

## Validation

- `sign_kit_smoke` (fast, a made-up map): a ridable room with a way into a house, one into a building's room and one into
  a cave, all no-ride: only the cave's has the sign, all three say `noride` in the exit words. Red without the change.
- `house_marks_smoke` (whole map): no way at which a house is drawn (a plot house, a house model, a front of the bake)
  has the no-ride sign, and ways elsewhere still have it. Red without the change.
- `death_post_smoke`, `exit_marks_smoke`: the other signs are unchanged.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.

## Independent review 2026-12-27 · 454e68162d0e · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 454e68162d0e
- verdict: land
- check: sign_kit_smoke, house_marks_smoke
- remaining: Picture check of room 9548 from the reported camera; test_fact_owners, test_folder_split, test_tools_conventions deferred while arch is frozen
- source: <storage>/reviews-1227/review-no-ride-809.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
