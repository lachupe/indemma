---
id: "MAPEDIT.1817"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "100fc37a5e2a1e0038aa9edee137ffff"
requested_at: "2026-12-30T21:47:54Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "22de55953097 2026-12-31"
landed_work: "59f97f25d20f"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "a4eacf8ef167927ff", "model": "opus", "day": "2027-01-01", "sha": "7905a77fa829", "verdict": "land", "check": ["test_model_water.py"], "source": "<storage>/topics/town-reports-1231/REVIEW-landed.md", "landed": "22de55953097 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
visual_proof: {"landed": "22de55953097 2026-12-31", "scope": "b048edad4873e91ad1a5c529c8483ba2b98723b880246954d2efa02f2eed75ed", "cameras": ["22010|6352:1.55:1716:6:3.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1817/8bc638765e6e4940f7d10817941d784c653892fe6f2dc522d9a287b06a186425-2027-01-01-22010-player.png", "<keep>/finds/after-pictures/MAPEDIT.1817/510b336465ad3be1700731c2eec4e0891eaf0fa5f768ac0f3788c972ae2aaceb-2027-01-01-22010-overview.png"], "condition": "Check every requested change in the reported room and inspect the whole room", "head": "7905a77fa82959a10b1dc2a5e556a89c298800b7", "reason": "yes: water falls from both bowls and fills the basin (22010-player)"}
closed: "2027-01-01"
---

# MAPEDIT.1817 — no watre in the fountain

## Request and captured context

```json
{
  "context": {
    "current_room": "22010",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22010"
  },
  "created_at": "2026-12-30T21:47:54Z",
  "description": "no watre in the fountain",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 239740,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 6,
      "looking_down_degrees": 3.1,
      "position": [
        6352,
        1.55,
        1716
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "100fc37a5e2a1e0038aa9edee137ffff",
  "rooms": [
    {
      "authored": {
        "centre": [
          423,
          -142
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          423,
          -142,
          0
        ]
      },
      "key": "mume:12711706",
      "map_id": "22010",
      "mmapper_cell": [
        423,
        -142,
        0
      ],
      "name": "The Shimmering Fountain"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:48:01.004Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the fountain at about 1.5 units height, looking roughly north (heading 6°, tilted down about 3°). The viewed room is The Shimmering Fountain (map id 22010), which the client shows as the current room. Its exits are north, east and south.

**What is drawn:**
- **Centre, ahead:** a tiered white stone fountain with a pointed finial on top, two flared basins, a column, and a lower spray of pale, translucent streaks falling into the base.
- **Basin, near and around the fountain:** a wide, pale blue-grey flat surface filling a circular stone rim. The rim is light stone with a wider step at its edge.
- **Far side and surroundings:** tall grey-trunked trees with yellow-gold foliage, a blue sky, and a grassy ground behind the rim.
- **Left (west):** green bushes and a dark shadowed trunk.
- **Right (east):** a wooden bench or deck edge with a plank surface.
- **Label:** a "Lamp" name box in the middle of the view, which is a 3D object label, not part of the room.
- **Overlays (not room content):** a minimap at top right, the bug-report dialog with the typed text, and the HUD.

**What looks wrong against the request ("no watre in the fountain"):**
- The request says the fountain has no water. The basin is filled with a flat, opaque, pale blue-grey surface, which is the most likely "water" the player means. It reads more like a solid slab or ice than water. Guess: the water surface is drawn as a solid plane instead of a shallow, transparent or missing layer.
- The spray at the base also looks like thin, pale streaks rather than falling water, so the water effect may be broken as well (guess).

**Also seen:** nothing clearly floating or sunken. The minimap and bug dialog are overlays, not map geometry.

**Likely target:** The Shimmering Fountain, map id 22010. Confidence is high, since the title, viewed room and current room all match, and the fountain is central in the view. The specific piece is the basin's water surface, but that is a guess.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Shimmering Fountain 22010 has water in its basins.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1817.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_model_water.py, model_water_smoke
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2026-12-31 · 59f97f25d20f · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 59f97f25d20f
- verdict: land
- check: elven_roof_smoke, test_model_water.py, model_water_smoke
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

22010 on 731735053e: the fountain holds water in all three basins and it runs down. Right. (storage/topics/town-reports-1231/pics-main/fountain.png)

## Independent review 2027-01-01 · 7905a77fa829 · a4eacf8ef167927ff

- reviewer: a4eacf8ef167927ff
- model: opus
- day: 2027-01-01
- sha: 7905a77fa829
- verdict: land
- check: test_model_water.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2027-01-01: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1817/8bc638765e6e4940f7d10817941d784c653892fe6f2dc522d9a287b06a186425-2027-01-01-22010-player.png
- <keep>/finds/after-pictures/MAPEDIT.1817/510b336465ad3be1700731c2eec4e0891eaf0fa5f768ac0f3788c972ae2aaceb-2027-01-01-22010-overview.png
