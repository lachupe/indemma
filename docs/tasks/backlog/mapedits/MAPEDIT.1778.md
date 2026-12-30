---
id: "MAPEDIT.1778"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "98e64e1b39b4ed94460f91a565e209f3"
requested_at: "2026-12-29T23:53:17Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Open Players online with the Transcript up: no empty prompt lines are added", "visual": "Seen in the game: no empty prompt lines are added"}
topic_plan: "self"
fast_check: "quiet_read_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "e8b6c18b512d 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["wave4_dialogs_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "e8b6c18b512d 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "e8b6c18b512d 2026-12-30", "scope": "8cfbc89fc5d82716a3c9859e86158b8dd7c829d7c7cbd65538c9bf202b8ad94e", "cameras": ["1669|224:15.79:848.65:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1778/b2dbc65383ef3aedd2a53a3a45bcf22a175e1bd22a25433bffd15a9a610addee-2026-12-31-1669-player.png", "<keep>/finds/after-pictures/MAPEDIT.1778/3ca94b73d28c4dc7bc52b52d16e2aecf2f53bdfe1186a4432484d9950b1c3a7a-2026-12-31-1669-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1778/11bf5d510289954505c6990eaf13df8751862fcbc0fecbbe8b065f1fc1280712-2026-12-31-transcript-after-three-whois.png"], "condition": "Seen in the game: no empty prompt lines are added", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: after three whois the Transcript holds no run of bare prompts and the result is readable (transcript-after-three-whois)"}
closed: "2026-12-31"
---

# MAPEDIT.1778 — Each whois results in a new prompt in transcript. I cannot see results, but new prompt comes. We can

## Request and captured context

```json
{
  "context": {
    "current_room": "1669",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1669"
  },
  "created_at": "2026-12-29T23:53:17Z",
  "description": "Each whois results in a new prompt in transcript. I cannot see results, but new prompt comes. We can avoid this",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 175756,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        224,
        15.79,
        848.65
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "98e64e1b39b4ed94460f91a565e209f3",
  "rooms": [
    {
      "authored": {
        "centre": [
          40,
          -87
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
          40,
          -87,
          0
        ]
      },
      "key": "mume:12235545",
      "map_id": "1669",
      "mmapper_cell": [
        40,
        -87,
        0
      ],
      "name": "Osse's Well"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T23:53:24.015Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0), tilted about 46° down, from a high position over the courtyard. The viewed and current room is Osse's Well (map id 1669), and the player stands at its centre, beside the well.

**2. What is drawn:**
- **Centre:** an octagonal stone well with a pale grey-beige rim and columns. The water is teal, with a bucket or rope hanging into it.
- **Above the well:** a dark grey canopy with a gold-yellow band along its front edge.
- **Ground:** grey-brown flagstones around the well, with pale grey paving at the edges.
- **Player:** a figure in dark clothing stands on the south side of the well, with a teal ring under its feet, which looks like a selection or position marker.
- **Props:** a small pale square tile with the label "map" lies to the west (left) of the well.
- **Edges:** dark grey walls or foliage frame the left and right sides of the view.
- **Overlay windows** (not 3D scene): a "Curifil" dialog, a bug-report text box reading "results, but new prompt comes", and a "Players online" list. In that list, Belathor's Whois button is highlighted.
- **Transcript:** after each Whois line, a new `*#~ CW>` prompt appears, one line per result, which is the behaviour the request describes.

**3. What looks wrong against the request:**
- The room and well look intact. The problem is in the transcript, not the map: each Whois output is followed by its own prompt line.
- **Also seen:** a pale grey slab or block sits at the bottom centre of the view, south of the well, and may be a stray piece or a wall end.

**4. Likely target:** The request concerns the client's Whois handling and the transcript, not a map piece. The only captured room is Osse's Well (1669), which is only context. My confidence that the room is involved is low, about 20%. The Whois and transcript behaviour is clearly visible in the screenshot, so that part is high confidence.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Open Players online with the Transcript up: no empty prompt lines are added.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1778.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: wave4_dialogs_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: wave4_dialogs_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1778/b2dbc65383ef3aedd2a53a3a45bcf22a175e1bd22a25433bffd15a9a610addee-2026-12-31-1669-player.png
- <keep>/finds/after-pictures/MAPEDIT.1778/3ca94b73d28c4dc7bc52b52d16e2aecf2f53bdfe1186a4432484d9950b1c3a7a-2026-12-31-1669-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1778/11bf5d510289954505c6990eaf13df8751862fcbc0fecbbe8b065f1fc1280712-2026-12-31-transcript-after-three-whois.png
