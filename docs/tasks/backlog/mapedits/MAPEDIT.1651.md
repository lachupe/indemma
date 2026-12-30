---
id: "MAPEDIT.1651"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9baaa21fa501346d8c4d7301411194fb"
requested_at: "2026-12-29T15:34:15Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The question about leaving retirement stands as a card with yes and no"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke"
deep_check: "TestQuestionLines in indemma-libs, landing gate"
landed: "5eb503d3d610 2026-12-30"
landed_work: "352c23dcf063"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["question_card_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "5eb503d3d610 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "5eb503d3d610 2026-12-30", "scope": "2ab475e32e6e47f571bbde5d7fb277fcda0efb7e390aa71397fe8f9f75e2d1e7", "cameras": ["18052|-461:26.25:1256.81:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1651/50be6d65457078f30e5f3085414f7eb2985e26a8aabfccbe017e9c4cafb70b1f-2026-12-31-18052-player.png", "<keep>/finds/after-pictures/MAPEDIT.1651/4f25232e7f934757d826dba6d8c329751472e7f22428b37a12cdf8644be5a741-2026-12-31-18052-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1651/21dc80a271eb5d387a04f7e95949d1db0998e18d0fc618af28afcc62e77fb3af-2026-12-31-question-card.png"], "condition": "The question about leaving retirement stands as a card with yes and no", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: the question stands as a framed card at the top centre, 'Are you sure you want to leave retirement?', with buttons yes and no (question-card)"}
closed: "2026-12-31"
---

# MAPEDIT.1651 — Oh, this quistion did NOT appear on my screen, this needs a raise and be shown as selection

## Request and captured context

```json
{
  "context": {
    "current_room": "18052",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18052"
  },
  "created_at": "2026-12-29T15:34:15Z",
  "description": "Oh, this quistion did NOT appear on my screen, this needs a raise and be shown as selection",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 111282,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -461,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "9baaa21fa501346d8c4d7301411194fb",
  "rooms": [
    {
      "authored": {
        "centre": [
          -3,
          -112
        ],
        "frame": "space:halls-of-awaiting",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:halls-of-awaiting",
        "position": [
          -3,
          -112,
          0
        ]
      },
      "key": "mume:4489332",
      "map_id": "18052",
      "mmapper_cell": [
        -3,
        -112,
        0
      ],
      "name": "Halls of Awaiting"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:34:26.661Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0) from high above, tilted about 46° down with a 40° field of view. The player, Agronom, stands in the lower-middle of the view. The viewed room is 18052, Halls of Awaiting. The stated camera position is far from the room's cell in the display frame, so the room match is uncertain.

**2. What is drawn:**
- **Ground:** A dark grey-brown flagstone floor covers most of the view.
- **Far side (north):** A pale stone wall with three pointed arched windows runs across the upper middle. A dark stone block with a small lit fire or brazier sits against it on the left.
- **Left:** A dark stone chair-like structure, and a "chessboard" prop on the floor.
- **Centre:** A figure labelled "Steward" stands near the wall. The player's figure is lower-centre with a cyan selection ring.
- **Right and top right:** Dark grey brick or stone wall surfaces. A dark slab lies on the floor at lower right.
- **Overlay:** A small minimap at top right shows grey room squares. A bug-report text box sits at bottom centre over the view, containing the typed text "…een, this needs a raise and be shown as selection". The transcript shows the "#createticket … add a picture of your screen? It is queued once you answer" line, and repeated "[yes/no]" prompts.

**3. What looks wrong against the request:**
- The request says the question did not appear on screen and should be raised and shown as a selection. In the picture, the question exists only as a line in the transcript and as the bug-report text box. No yes/no selection dialog is visible over the view.
- Also seen: the wall arrangement at upper right is uneven. The dark walls and floor edges do not clearly match a single room outline.

**4. Likely target:** The request most likely points at the bug-report or question prompt overlay (the "add a picture of your screen?" dialog), not at a map piece. Confidence is moderate. The room match is Halls of Awaiting (18052), with lower confidence because of the camera position.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- When MUME waits for an answer to a question with listed choices, a card with the question and one button per choice stands over the other windows
- A press sends that choice once; the card closes when the question is answered in any way or the connection ends
- Nothing is answered by itself; Escape hides the card and sends nothing
- The core's automatic reads wait while a question is open

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1651.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Review 2: library fix/question-1651-1229@74114b8842 LAND; client fix/question-card-1651-1229@5eb503d3d6 HOLD: the client's own timed commands (coins, news, people, shop first step) pass its gate while a question is open. Being corrected. Order: library on the libs' main, native rebuild, then client.

## Note 2026-12-29

Client reviewed LAND at ab7f325f27; joined in integration/reports-client-1230 (with one more line: a held-back gift is not called sent). Needs indemma-libs fix/question-1651-1229@74114b8842 on the libs' main and a native rebuild first.

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: question_card_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1651/50be6d65457078f30e5f3085414f7eb2985e26a8aabfccbe017e9c4cafb70b1f-2026-12-31-18052-player.png
- <keep>/finds/after-pictures/MAPEDIT.1651/4f25232e7f934757d826dba6d8c329751472e7f22428b37a12cdf8644be5a741-2026-12-31-18052-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1651/21dc80a271eb5d387a04f7e95949d1db0998e18d0fc618af28afcc62e77fb3af-2026-12-31-question-card.png
