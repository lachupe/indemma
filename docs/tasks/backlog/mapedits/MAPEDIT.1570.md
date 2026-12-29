---
id: "MAPEDIT.1570"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a8cd742bd5702c157382b0464f7e5f51"
requested_at: "2026-12-27T00:23:36Z"
verification: {"visual": "Identify the south entrance as the main house from 105225 and verify the return from 105227."}
topic_plan: "self"
fast_check: "tests.test_side_frames"
deep_check: "Inspect the arch, stair and landing from 105225 and 105227 on the combined world."
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "9d70848e95d8 2026-12-29"
review: {"reviewer": "arch_review and arch_fresh", "model": "Codex", "day": "2026-12-28", "sha": "9d70848e95", "verdict": "land", "check": ["test_rivendell_interiors.py"], "remaining": "Visual acceptance after bake containing 9d70848e95. Inspect both approaches and saved high view for duplicate trim on fade and western shell gap.", "source": "storage/topics/rivendell-final-1228/review.md and review2.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "9d70848e95d8 2026-12-29"}
stage: "shots"
stage_note: "landed 2026-12-29; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the rest of the work: Visual acceptance after bake containing 9d70848e95. Inspect both approaches and saved high view for duplicate trim on fade and western shell gap.; the picture check (the request stores a camera)"
---

# MAPEDIT.1570 — For example this exit south is the entrance to the main house

## Request and captured context

```json
{
  "context": {
    "current_room": "105225",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105225"
  },
  "created_at": "2026-12-27T00:23:36Z",
  "description": "For example this exit south is the entrance to the main house",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 207918,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.3,
      "looking_down_degrees": 54.7,
      "position": [
        5887.91,
        149.69,
        -115.66
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a8cd742bd5702c157382b0464f7e5f51",
  "rooms": [
    {
      "authored": {
        "centre": [
          398.5,
          -4
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          2,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          394,
          -21,
          0
        ]
      },
      "key": "mume:14834",
      "map_id": "105225",
      "mmapper_cell": [
        398,
        -4,
        0
      ],
      "name": "Northern Entrance of the Last Homely Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:23:42.418Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading 2.3°), tilted about 55° down, from a high vantage point over the town. The viewed room is 105225, Northern Entrance of the Last Homely Home, which is also the current room. The room panel at top left matches it.

**2. What is drawn:**
- **Ground:** Mostly green grass. A broad grey-brown dirt path runs north-south through the centre-lower part of the view, widening into a yard.
- **Walls:** Long cream/white stone walls run east-west across the middle distance, with a gap or opening where the path passes through. Further right, a white boundary wall runs north-south along the eastern edge.
- **Buildings:** Many cream-walled buildings with grey slate pitched roofs. Some sit north of the wall, others east and south-east of the path. A large building with a grey roof sits in the lower centre, near the path's southern end.
- **Props:** Scattered dark green trees and shrubs, mostly north of the walls. A few small dark objects sit on the path.
- **Labels/figures:** No floating labels are visible. The chat log covers the lower-left of the view, so anything there is hidden.

**3. What looks wrong against the request:** The request says the south exit should be the entrance to the main house. I can see the path heading south from the lower centre toward the large grey-roofed building, which fits that idea. I cannot confirm from the picture where the room's south exit is drawn or whether it meets that building's entrance. The room description mentions a spiral stair and a tower, but I cannot identify a clear tower column in this view.

**Also seen:** The chat log overlays the lower-left map. Some wall segments appear to end abruptly near the path, which may be gaps.

**4. Likely target:** Room 105225 (Northern Entrance of the Last Homely Home), the south exit, which should lead to the main house on the path. Confidence is moderate: the room is clearly the viewed one, but the exact exit and building are guesses from the rooftop layout.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 105225 the south arch must read as the way into the main house. No adjacent gap should look like a second entrance.
- Check the stair and the return from 105227 in the combined world. Preserve both directions and compare the reported view independently of the shell fix in FIX.1992.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1570.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Related evidence · 27 December 2026

Check together with the shell gap in FIX.1992 and the route in MAPEDIT.1569.

## Independent review 2026-12-28 · 9d70848e95 · arch_review and arch_fresh

- reviewer: arch_review and arch_fresh
- model: Codex
- day: 2026-12-28
- sha: 9d70848e95
- verdict: land
- check: test_rivendell_interiors.py
- remaining: Visual acceptance after bake containing 9d70848e95. Inspect both approaches and saved high view for duplicate trim on fade and western shell gap.
- source: storage/topics/rivendell-final-1228/review.md and review2.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Note 2026-12-28

NB5 baseline checks/01-main.png shows arch. checks/02-return.png at 105227 north shows apparent blocked return, investigated as MAPEDIT.1569. Trim tested clear on NB5 assets, sent to Bake 03ba17278259. Verify after landing.
