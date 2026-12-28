---
id: "MAPEDIT.1564"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "15f56abc125a7daf32db557b9ec9c5e8"
requested_at: "2026-12-27T00:08:48Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "focused test of the changed rule"
deep_check: "fresh review, and the stored camera view after the bake"
implementers: ["Grey Havens and Harlond map edits", "Havens mapedits", "dde89bf7-a5a8-4a42-b994-209da2021bfc"]
landed: "ed95a4c6c333 2026-12-28"
landed_work: "7adc4ced1552"
review: {"reviewer": "indemma-reviewer (Havens)", "day": "2026-12-27", "sha": "ed95a4c6c333", "verdict": "land", "check": ["bridge_placeholders_smoke"], "source": "fresh indemma-reviewer subagent, 2026-12-27, judged ed95a4c6c3", "topic": {}, "recorded_by": "dde89bf7-a5a8-4a42-b994-209da2021bfc", "landed": "ed95a4c6c333 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1564 — This here does not look correct. the bridge floats, the bridge is very simple and should be replaced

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

## What the picture shows

**View:** The camera looks almost due north (heading 352°) from a high, angled position, looking down about 51°. The viewed room is Harlond East Gate (map id 1122), which is also the current room. The player figure stands on sand near the bottom centre of the view.

**What is drawn:**
- **Ground:** Pale beige sand fills the centre and left. Blue-grey water surrounds the middle and right, with the sea to the north and east.
- **Bridge:** A wooden plank deck runs diagonally from the centre-right toward the lower right, over water. It has two thin tan rails along its length and a short stepped ramp at its near end, close to the sand. Its far end extends over water and does not appear to rest on anything.
- **Left, on the sand:** A raised pale-green tile with grey block buildings, a low wall, and a thin pale path along its edge, probably a town or gate model.
- **Left, over water:** A large grey rounded boulder.
- **Upper centre:** A grey rock cliff with green shrubs along a low stone wall at the shoreline.
- **Bottom centre:** A low stone wall with rubble and a few bushes, running along the south edge.
- **Labels:** Letters "A" and "D" are drawn on the sand, left and right of the player.
- **Figure:** The player, with a cyan ring underfoot.

**What looks wrong against the request:**
- The bridge deck appears to float over the water at its far end, not sitting on supports or banks. The request says the bridge "floats" and is "very simple." It should be replaced with a sturdier, more detailed bridge that sits on the banks. The request does not say what material to use.
- Also seen: the overlay lists "Missing: white marble walls." The picture shows no white marble walls at the gate. The only walls are grey stone at the shore and south edge. The room text describes marble towers, so the gate structure is absent.
- Also seen: the "A" and "D" labels and the grey boulder appear to be unexplained overlay markers.

**Likely target:** Harlond East Gate (map id 1122). I am fairly confident (about 85%). The bridge is the piece the request points at, and it is the main visible structure over water. The missing marble walls are a secondary possibility.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From the stored camera at room 1122, the bridge is a real bridge model with supports, not a bare plank deck with two rails.
- No span hangs in the air: both ends meet their banks and the supports reach the bed (FIX.1988).

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1564.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Related evidence · 27 December 2026

FIX.1988 tracks the floating span separately from this replacement.

## Havens 2026-12-27

Cause: bridge 257 was a raft of 16 logs with no rails or supports. Change (branch claude/mapedit-havens-1227-118c91): object_bridges.gd build_log_bridge: round cross logs on two stringers, plank-free, trestle piles, posts and rails; an arm has its trestle at the outer end only. Built in code, no model or credits. It changes the only other log deck, 7619, too. Evidence: bridge_placeholders_smoke (feet at both ends, walk clear, turn), picture from the stored camera at 1122. Left: look again after the bake.

## Independent review 2026-12-27 · ed95a4c6c333 · indemma-reviewer (Havens)

- reviewer: indemma-reviewer (Havens)
- day: 2026-12-27
- sha: ed95a4c6c333
- verdict: land
- check: bridge_placeholders_smoke
- source: fresh indemma-reviewer subagent, 2026-12-27, judged ed95a4c6c3
- recorded_by: dde89bf7-a5a8-4a42-b994-209da2021bfc

## Note 2026-12-27

Havens 2026-12-27, pictures at c9760ad949 (main e741f3eda2 world, not yet baked for this branch): from 1122 and from the river the plank slab reads as a log bridge with stringers and rails resting on both banks. Gate and the five bridge and waterfront smokes passed. Left: the look after the next bake.

## Pictures after the bake, 2026-12-28

Good: log bridge with rails, stringers and trestles, both banks met. bridge1564. arch storage/rented/results/main-1228-083721-3955778 (main deb2541994)

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
