---
id: "FIX.1991"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["a2a70c86f29a523a549182169230838e", "dbccc4e37a0f5221e78cf4b6963bb864", "abf1f3af4d007b0055014609be7a7ddc"]
verification: {"scenario": "An open path beneath the automatic house keeps its full width and the door works both ways.", "visual": "The path in 101329 and the arch in 105212 show no floating exterior."}
topic_plan: "self"
fast_check: "tests.test_layout_py_placement.LegendHouseTest"
deep_check: "Inspect the two approaches and enter the west study in both directions after baking."
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "01a2b519-b087-72a1-b066-a858a9728f49", "House kit Rivendell", "House kit Rivendell pine"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1991 — Rivendell shows floating upper boxes and a neighbouring instance on the pine approach

## Goal and scope

Rivendell shows floating upper boxes and a neighbouring instance on the pine approach.

## Covers

### Path Bordered by Pine Trees (101329)

> This house box rendering upstairs - this is problematic.

a2a70c86f29a523a549182169230838e · <keep>/finds/request-pictures/a2a70c86f29a523a549182169230838e.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "101329",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101329"
  },
  "created_at": "2026-12-27T00:20:46Z",
  "description": "This house box rendering upstairs - this is problematic.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 219456,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 27.5,
      "looking_down_degrees": 30.4,
      "position": [
        5769.24,
        42.42,
        -128.68
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a2a70c86f29a523a549182169230838e",
  "rooms": [
    {
      "authored": {
        "centre": [
          388.75,
          -21.75
        ],
        "frame": "space:rivendell-2",
        "size": [
          0.5,
          5.5
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          389,
          -22,
          -0.0326087474822998
        ]
      },
      "key": "mume:4367437",
      "map_id": "101329",
      "mmapper_cell": [
        386,
        -19,
        0
      ],
      "name": "Path Bordered by Pine Trees"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:20:53.131Z"
  }
}
```

### Path Bordered by Pine Trees (101329)

> And everything hangs in the air

dbccc4e37a0f5221e78cf4b6963bb864 · <keep>/finds/request-pictures/dbccc4e37a0f5221e78cf4b6963bb864.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "101329",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101329"
  },
  "created_at": "2026-12-27T00:21:04Z",
  "description": "And everything hangs in the air",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 211416,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 56.1,
      "looking_down_degrees": 14.6,
      "position": [
        5733.87,
        20.3,
        -148.41
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "dbccc4e37a0f5221e78cf4b6963bb864",
  "rooms": [
    {
      "authored": {
        "centre": [
          388.75,
          -21.75
        ],
        "frame": "space:rivendell-2",
        "size": [
          0.5,
          5.5
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          389,
          -22,
          -0.0326087474822998
        ]
      },
      "key": "mume:4367437",
      "map_id": "101329",
      "mmapper_cell": [
        386,
        -19,
        0
      ],
      "name": "Path Bordered by Pine Trees"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:21:11.181Z"
  }
}
```

### Graceful Archway (105212)

> This room to the west is an instance, why does it have a box in the "real" world?

abf1f3af4d007b0055014609be7a7ddc · <keep>/finds/request-pictures/abf1f3af4d007b0055014609be7a7ddc.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "105212",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105212"
  },
  "created_at": "2026-12-27T00:21:42Z",
  "description": "This room to the west is an instance, why does it have a box in the \"real\" world?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 240256,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 3.1,
      "looking_down_degrees": 40.1,
      "position": [
        5821.67,
        35.79,
        -132.35
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "abf1f3af4d007b0055014609be7a7ddc",
  "rooms": [
    {
      "authored": {
        "centre": [
          390,
          -24
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          5
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          390,
          -24,
          -0.375
        ]
      },
      "key": "mume:5247016",
      "map_id": "105212",
      "mmapper_cell": [
        394,
        -5,
        0
      ],
      "name": "Graceful Archway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:21:48.911Z"
  }
}
```

## Acceptance

- From the pine path 101329 and both approaches to the arch 105212 there is no unsupported house above the open path. Check the upper view too.
- The west door still leads into Sarion's Study 110065 and back. Its instance interior stays in its own frame.
- A legend house with space for its exterior keeps it. A basement, a neighbouring edge or a room in another frame alone does not displace it.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.

## Audit against git 2026-12-27

Checked against git: af5d8bb0da (integration/rivendell-finish-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with 01a2b484-7cd8-7d62-942e-dcd483625d8a, who can pick it up again for what is left. Its last stage note was: Included in nb3. Pending combined package checks and visual inspection. Staggered descents joined, 31 town and hill tests passed. See storage/topics/feat-633/rivendell-finish-1227/verification.md.

## Note 2026-12-28

NB5 main a3dc2e22ee. Packed study has no exterior footprint, no roof plan and both ways exist. See storage/topics/rivendell-final-1228/shells-nb5.log and checks/06-pines.png, 07-arch.png, 08-support.png, 12-study.png and 13-west.png. Both faces of open study entrance visible. No floating study box in these views. Saved elevated cameras remain to check.

## House kit check 2026-12-30

Fix e582efed87 is on main. The pictures of 28 December (storage/topics/rivendell-final-1228/checks) show no floating house at the pine path and the arch. The saved elevated cameras were not replayed.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
