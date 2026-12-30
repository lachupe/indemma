---
id: "FIX.1994"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["200f2cfabd452897a4d94eda4211ecd9", "640ce74567a73f2df7a863bfb1918d5f"]
verification: {"scenario": "Check both sides at 9547 and 9569 against the intended timber kit. Verify solid coverage without hiding doors or windows."}
topic_plan: "self"
fast_check: "headless rule tests for the changed rule"
deep_check: "quick_gate landing on the tip; pictures of the room after the bake"
implementers: ["Homestead map edits: Ingrove, log walls, floors", "Homestead mapedits", "d0b81525-ae09-41a5-8f2f-9af3ea661568"]
landed: "79b03fa24b36 2026-12-28"
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1994 — Ingrove house panels show old surfaces and gaps

## Goal and scope

Ingrove house panels show old surfaces and gaps.

## Covers

### Humble Home (9547)

> And this house inside - uses old wall kit?

200f2cfabd452897a4d94eda4211ecd9 · <keep>/finds/request-pictures/200f2cfabd452897a4d94eda4211ecd9.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "9547",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9547"
  },
  "created_at": "2026-12-27T00:27:10Z",
  "description": "And this house inside - uses old wall kit?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 192346,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 85.5,
      "looking_down_degrees": 24.6,
      "position": [
        7565.26,
        10.7,
        610.49
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "200f2cfabd452897a4d94eda4211ecd9",
  "rooms": [
    {
      "authored": {
        "centre": [
          501,
          -73
        ],
        "frame": "space:humble-home",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:humble-home",
        "position": [
          501,
          -73,
          -1
        ]
      },
      "key": "mume:8488284",
      "map_id": "9547",
      "mmapper_cell": [
        501,
        -73,
        -1
      ],
      "name": "Humble Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:27:17.006Z"
  }
}
```

### Homestead Road (9569)

> Broken wall kit, with holes.

640ce74567a73f2df7a863bfb1918d5f · <keep>/finds/request-pictures/640ce74567a73f2df7a863bfb1918d5f.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "9569",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9569"
  },
  "created_at": "2026-12-27T00:30:46Z",
  "description": "Broken wall kit, with holes.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 167854,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 255.4,
      "looking_down_degrees": -2,
      "position": [
        7856,
        1.55,
        464
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "640ce74567a73f2df7a863bfb1918d5f",
  "rooms": [
    {
      "authored": {
        "centre": [
          517,
          -64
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
          517,
          -64,
          0
        ]
      },
      "key": "mume:13718106",
      "map_id": "9569",
      "mmapper_cell": [
        517,
        -64,
        0
      ],
      "name": "Homestead Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:30:52.607Z"
  }
}
```

## Acceptance

- At 9547 and 9569, both sides of the house panels show the intended timber kit.
- Coverage is solid, with no holes, and no door or window is hidden.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.

## Homestead work 2026-12-27

Cause: the builder-people step took 'mannish' from a room reading over the site's Beorning word, so 9547 and others wore the Mannish stone kit (the old kit, with holes at 9569). Change (357fa9f3d8, ADR 0568): a word that only names what the site's people are sized as gives way to the site's word, and a Beorning room with no stated walls wears log walls, not a kit. All Ingrove is now Beorning. Not the same cause as MAPEDIT.1573 (that one is log thickness). Other rooms change too: table in MAPEDIT.1572. Evidence: tests.test_folk_people, tests.test_beorning_walls. Left: needs the bake (people step, rooms), then look at 9547 and 9569.

## Independent review 2026-12-27 · 79b03fa24b · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: 79b03fa24b
- verdict: land
- check: test_beorning_walls.py, test_folk_people.py
- remaining: Needs the bake; then faces at 9547 and 9569
- source: subagent review report, Homestead mapedits session 2026-12-27
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## House kit 2026-12-27

House kit (Rivendell) lead: no collision, keep the general ADR 0568 rule. After merging nb3, check the roof and shell of 17287, a fitted cottage there (tools/place_by_hand/housekit-trail-1226.json).

## Independent review 2026-12-27 · 34ae7a2051 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: 34ae7a2051
- verdict: land
- check: test_beorning_walls.py, test_folk_people.py
- remaining: The bake, then the walls inside 9547 and 9569
- source: subagent split review at 22877bd8df; 34ae7a2051 adds only the tool-written stand-in rows
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## Hand-over 2026-12-27

claude/mapedit-homestead-logs-floors-1227 @ 34ae7a205118ec87f5c598cae18a35523a65f646 (split from the Ingrove work). Landing gate on the rented machine PASSED (3 of 3 Godot parts, 39 python modules); needs a bake.

## Verification 2026-12-28: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1994/4f6b11600fca697f6d1b16feef4418b95a8cb67fa2cb240e68b54d10de7ddf28-2026-12-28-9547-player.png
- <keep>/finds/after-pictures/FIX.1994/db2b3706c89f4bac8b3c0a2187ecfec6b2855a4bb5c8c44536fcd547faf9f622-2026-12-28-9569-player.png
- <keep>/finds/after-pictures/FIX.1994/cfc194d41553de5b22cc64741d98ebc3adb3ff1546179bf173f5c330a7e3484f-2026-12-28-9547-overview.png

## Verification 2026-12-28: failed

The landing a3dc2e22eecb names it in a `Fixes:` trailer, but its rooms (9547) printed the same before and after the package (tools/room_changes.py show FIX.1994): an unchanged room cannot pass, so it is open again.

## House kit check 2026-12-30

Fixes 79b03fa24b and f666c90217 are on main. Rooms 9547 and 9569 have log walls, and the pictures of 28 December passed. The 'failed' entry of the same day only said that the room printed the same before and after that one package.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
