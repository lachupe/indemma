---
id: "MAPEDIT.1798"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dfe58a78c4ce498b3feeb1f65489cd76"
requested_at: "2026-12-30T00:27:00Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Hover an effect's icon: the tooltip says how long it has been on and about how long is left", "visual": "Seen in the game: the tooltip says how long it has been on and about how long is left"}
topic_plan: "self"
fast_check: "effects_strip_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "8314b275b6e3 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["effects_strip_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "8314b275b6e3 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "8314b275b6e3 2026-12-30", "scope": "acedd359687e47f05d825592dcdde2b3969bdf84048b57780f2c5e8bfad6b58a", "cameras": ["117078|3465.89:20.32:1202.33:84:38.4"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1798/2a421ab428540ced2409c21d6efb8a0fef82049c9e9a53b74c21a8806993788e-2026-12-31-117078-player.png", "<keep>/finds/after-pictures/MAPEDIT.1798/24b74acb47047c439a2c8b823395599469d9446e81d8d3907f9aff17b9e5737b-2026-12-31-117078-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1798/f1cbc315917def42eb5bf0ba6df8b8e688a339b451313351ed3c97064a35f1cf-2026-12-31-tooltip.png"], "condition": "Seen in the game: the tooltip says how long it has been on and about how long is left", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: the Shield tooltip gives the times (tooltip)"}
closed: "2026-12-31"
---

# MAPEDIT.1798 — dont we have spells timers? Why dont we show them in the tooltip at least?

## Request and captured context

```json
{
  "context": {
    "current_room": "117078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117078"
  },
  "created_at": "2026-12-30T00:27:00Z",
  "description": "dont we have spells timers? Why dont we show them in the tooltip at least?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 173812,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 84,
      "looking_down_degrees": 38.4,
      "position": [
        3465.89,
        20.32,
        1202.33
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "dfe58a78c4ce498b3feeb1f65489cd76",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -110
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -110,
          0.434782594442368
        ]
      },
      "key": "mume:15496063",
      "map_id": "117078",
      "mmapper_cell": [
        244,
        -110,
        0
      ],
      "name": "Sign of the Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:27:07.546Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks east (heading 84°, nearly due east) and tilts down about 38°, at height 20.3, down a cobbled street between timber-framed buildings. The viewed room is Sign of the Prancing Pony Inn (map id 117078), which is also the current room.

2. **What is drawn:**
   - **Ground:** Grey-blue cobblestones, with a darker, worn track running up the middle.
   - **Left (west) side:** Dark timber-framed walls with diagonal bracing and windows, plus a hanging banner showing a white horse on blue.
   - **Right (east) side:** Grey stone walls, timber framing, and a small orange lantern glow near the edge.
   - **Centre-right:** A large grey stone fountain with blue water, labelled "Iodvin" nearby.
   - **Foreground centre:** A pack horse labelled "Pack horse".
   - **Figures:** A character near the horse, and Iodvin the Beorning (labelled) by the fountain, with a blue selection ring.
   - **Overlay:** Top-left shows the Shield tooltip ("A shield of force: harder to hit, missiles turned."). A minimap of Bree is top-right, and a bug-report text box sits mid-lower screen.

3. **Against the request:** The request asks for spell timers to be shown in the tooltip. The Shield tooltip has no duration or remaining-time line, so the timer is missing from the tooltip. This is a UI issue, not a map issue; no map element is wrong against the request's words.
   - **Also seen:** Nothing in the 3D scene looks broken (no gaps, floating or sunken pieces, or overlapping walls). The minimap shows only ordinary room cells.

4. **Likely target:** Sign of the Prancing Pony Inn (map id 117078) is the viewed room, but the request concerns the spell tooltip rather than any room. I am fairly sure no map piece is the point of the request. The inn is only the location the screenshot was taken in.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Hover an effect's icon: the tooltip says how long it has been on and about how long is left.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1798.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 9438b8589138 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 9438b8589138
- verdict: land
- check: effects_strip_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-c.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: effects_strip_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1798/2a421ab428540ced2409c21d6efb8a0fef82049c9e9a53b74c21a8806993788e-2026-12-31-117078-player.png
- <keep>/finds/after-pictures/MAPEDIT.1798/24b74acb47047c439a2c8b823395599469d9446e81d8d3907f9aff17b9e5737b-2026-12-31-117078-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1798/f1cbc315917def42eb5bf0ba6df8b8e688a339b451313351ed3c97064a35f1cf-2026-12-31-tooltip.png
