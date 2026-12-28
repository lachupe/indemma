---
id: "FIX.1988"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["15f56abc125a7daf32db557b9ec9c5e8"]
verification: {"scenario": "Check the actual span visible from 1122 against both banks. Keep the replacement design on the related map edit."}
topic_plan: "self"
fast_check: "focused test of the changed rule"
deep_check: "fresh review, and the stored camera view after the bake"
implementers: ["Grey Havens and Harlond map edits", "Havens mapedits", "dde89bf7-a5a8-4a42-b994-209da2021bfc"]
landed: "ed95a4c6c333 2026-12-28"
landed_work: "7adc4ced1552"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1988 — Harlond east approach bridge hangs above its support

## Goal and scope

Harlond east approach bridge hangs above its support.

## Covers

### Harlond East Gate (1122)

> This here does not look correct. the bridge floats, the bridge is very simple and should be replaced.

15f56abc125a7daf32db557b9ec9c5e8 · <keep>/finds/request-pictures/15f56abc125a7daf32db557b9ec9c5e8.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "1122",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1122"
  },
  "created_at": "2026-12-27T00:08:48Z",
  "description": "This here does not look correct. the bridge floats, the bridge is very simple and should be replaced.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 171060,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352.4,
      "looking_down_degrees": 51,
      "position": [
        580.14,
        39.23,
        686.85
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "15f56abc125a7daf32db557b9ec9c5e8",
  "rooms": [
    {
      "authored": {
        "centre": [
          62,
          -76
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
          62,
          -76,
          0.021654212847352
        ]
      },
      "key": "mume:10231973",
      "map_id": "1122",
      "mmapper_cell": [
        62,
        -76,
        0
      ],
      "name": "Harlond East Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:08:54.973Z"
  }
}
```

## Acceptance

- From the stored camera at room 1122 and from under the span at 1384, no part of bridge 257 hangs without support; both ends meet their banks.

Check the actual span visible from 1122 against both banks. Keep the replacement design on the related map edit.

MAPEDIT.1564 covers the replacement. Check bridge 257 from 1122 and underneath at 1384.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.

## Havens 2026-12-27

Built in the branch (object_bridges.gd build_log_bridge; cause and evidence as in MAPEDIT.1564). Left: the check proves only modelled feet at both ends. Under-span views from 1384 are not conclusive (the client fades the bridge there), so keep this open until that view is seen after the bake.

## Note 2026-12-27

Havens 2026-12-27, pictures at c9760ad949 (main e741f3eda2 world, rented machine), from room 1375 so the bridge draws opaque, seen from the river below: the log span rests on the rock banks at both ends and its posts run into the right bank; no part floats. There is no mid-river pier. Gate tools/quick_gate.sh --landing and waterfront_smoke, bridge_placeholders_smoke, bridge_deck_crowd_smoke, deck_one_walk_smoke, bridge_air_rules_smoke passed on that commit. Left: the look after the next bake, seen by someone other than the author.

## Pictures after the bake, 2026-12-28

Good: from 1122 and from the river at 1375 the span and trestles rest on the banks, no floating part seen. bridge1988e, bridge1988r. arch storage/rented/results/main-1228-083721-3955778 (main deb2541994)

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
