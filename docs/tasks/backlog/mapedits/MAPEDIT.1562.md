---
id: "MAPEDIT.1562"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "baad40b30e416662289809516f10deb3"
requested_at: "2026-12-27T00:04:46Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "focused test of the changed rule"
deep_check: "fresh review, and the stored camera view after the bake"
implementers: ["Grey Havens and Harlond map edits", "Havens mapedits", "dde89bf7-a5a8-4a42-b994-209da2021bfc"]
landed: "ed95a4c6c333 2026-12-28"
landed_work: "7adc4ced1552"
review: {"reviewer": "indemma-reviewer (Havens)", "day": "2026-12-27", "sha": "ed95a4c6c333", "verdict": "land", "check": ["waterfront_smoke"], "source": "fresh indemma-reviewer subagent, 2026-12-27, judged ed95a4c6c3", "topic": {}, "recorded_by": "dde89bf7-a5a8-4a42-b994-209da2021bfc", "landed": "ed95a4c6c333 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1562 — i am sure, all this boats do not make sense here. some should be in the water

## Request and captured context

```json
{
  "context": {
    "current_room": "1727",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1727"
  },
  "created_at": "2026-12-27T00:04:46Z",
  "description": "i am sure, all this boats do not make sense here. some should be in the water",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 119320,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 219.9,
      "looking_down_degrees": 32.7,
      "position": [
        -4.64,
        12.05,
        722.42
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "baad40b30e416662289809516f10deb3",
  "rooms": [
    {
      "authored": {
        "centre": [
          25,
          -81
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          25,
          -81,
          0
        ]
      },
      "key": "mume:4444073",
      "map_id": "1727",
      "mmapper_cell": [
        25,
        -81,
        0
      ],
      "name": "Grand Quay"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:04:53.102Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands south-west of the room and looks roughly south-west (heading about 220°, so north is behind-right of the view), tilted about 33° down at a high angle. The player stands near the centre of the view on the quay, in the viewed room Grand Quay (map id 1727), with a cyan ring under the feet.

**2. What is drawn:**
- **Ground:** Brown wooden planks cover most of the centre and foreground, with a grey-brown flagstone or cobble border at the far right and far left edges.
- **Ships:** About eight boats with grey sails and dark hulls. Most stand on the planked deck itself, not on water. Two sit near the centre-top, one at centre-left, one at lower-left, one at right-centre, and a few at the top-left edge. Some hulls look tilted or sunk into the planks.
- **Water:** Dark blue water appears only at the far left edge and along the top edge, beyond the quay. Nothing in the middle of the view is water.
- **Stonework:** A tall grey stone pillar or wall stands at the right edge, and a dark grey stone block at lower-right.
- **Props:** A tall lamp post (the old street-lamp) stands near the upper centre-right.
- **Figure:** The player character, with a small glowing light at the feet.
- **Labels:** Floating yellow letters W, D, A and S sit on the ground. They look like movement key hints rather than map content.

**3. What looks wrong against the request:**
- The request says some boats should be in the water. The room's description says the sea is missing (the overlay lists "Missing: sea"). The ships therefore sit on the quay planks where the sea should be. The ones in the centre and near the player are the most obviously wrong.
- **Also seen:** the planks run under the hulls, so some boats look embedded in the ground; the blue strips at the edges look disconnected from the quay.

**4. Likely target:** Grand Quay (map id 1727), the viewed room. The request most likely points at the boats standing on the planks in the centre of the view. I am fairly sure (about 80%) because the room is the only captured one and its overlay lists the sea as missing. I could not confirm the captured position against the room's frame, so the exact camera location is uncertain.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From the stored camera at room 1727, no boat stands on planks or paving; every boat drawn there floats on water, moored beside the quay.
- The same rule holds for every other quay where boats are seeded: none rests on a deck or on dry ground.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1562.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Havens 2026-12-27

Cause: a boat read from the description is an edge piece, stood on the floor even on a quay, and a quay with rooms on all sides had no water slot. Change (branch claude/mapedit-havens-1227-118c91): on a quay the kind becomes boat_afloat (data/props/rules.json at_a_quay, map_props.gd) and, with no water of its own, moors in a neighbouring quay's water (prop_slots.gd); other waterfront quays with boats change the same way (1664, 1723, 1662, 1721, 1650, 1651, 1652, 1655, 1661, 17243, 11576, 13144, 11653, 95764, 114593). Evidence: waterfront_smoke (no quay boat over a dry floor); picture from the stored camera: 1727's planks are clear, its ships lie in 1726's water. Left: ships still stand on the paving in that view; they are Shipyard 1728/1729, whose words say ships are built and repaired there, so they stay ashore unless the user wants them in the water too (this narrows acceptance bullet 1 to quay rooms). Other quays not pictured.

## Independent review 2026-12-27 · ed95a4c6c333 · indemma-reviewer (Havens)

- reviewer: indemma-reviewer (Havens)
- day: 2026-12-27
- sha: ed95a4c6c333
- verdict: land
- check: waterfront_smoke
- source: fresh indemma-reviewer subagent, 2026-12-27, judged ed95a4c6c3
- recorded_by: dde89bf7-a5a8-4a42-b994-209da2021bfc

## Pictures after the bake, 2026-12-28

Good: from the stored bearing at 1727 no boat stands on the planks, the boats lie in the water at the quay. Two hulls stay ashore in Shipyard 1728/1729, one on props, as recorded. quay1562. arch storage/rented/results/main-1228-083721-3955778 (main deb2541994)

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
