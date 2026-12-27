---
id: "MAPEDIT.1577"
kind: "mapedit"
status: "open"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "Status icons: the scroll, and a wound that stays"
request_id: "fe4fdddb5c65043a5f6ff9ecaa7a91bb"
requested_at: "2026-12-27T12:32:31Z"
verification: {"visual": "A wound the game no longer has leaves the trouble column at once; smoke tests/effects_strip_smoke.gd"}
topic_plan: "self"
fast_check: "tests/effects_strip_smoke.gd"
deep_check: "landing gate"
stage: "handed-over"
branch: "fix/status-icons-1227@33ab6f5002"
worktree: "dreamy-mclean-8271e7"
stage_note: "Holds integration/client-fixes-1227 @ 9362b6564f. 12 of 14 touched smokes pass; hud_palette_smoke (FIX.2089) and one check of effects_strip_smoke (FIX.2090) fail the same way on main 049c22b380. Needs indemma-libs fix/no-wounds-to-bind-1227 @ 7f1b952b1d"
assignment: {"session": "796d62fe-de2e-46c6-b48e-f342f1865d82", "name": "Status icons: the scroll, and a wound that stays", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "dreamy-mclean-8271e7", "branch": "fix/status-icons-1227@33ab6f5002", "started": "2026-12-27T14:29:13Z"}
implementers: ["796d62fe-de2e-46c6-b48e-f342f1865d82", "Status icons", "Status icons: the scroll, and a wound that stays"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "indemma-libs:7f1b952b1d68", "verdict": "land", "check": ["indemma-libs:TestCombatLines", "indemma-libs:TestFrontend"], "remaining": "core/MMapper rebuild and pin bump; visual acceptance / picture check; bound wounds remain until next stat", "source": "<storage>/reviews-1227/review-status-icons.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# MAPEDIT.1577 — wound is gone already but icon remains

## Request and captured context

```json
{
  "context": {
    "current_room": "74",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "74"
  },
  "created_at": "2026-12-27T12:32:31Z",
  "description": "wound is gone already but icon remains",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 146770,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        45,
        21.39,
        180.1
      ]
    },
    "format": "webp",
    "height": 1032,
    "width": 1920
  },
  "request_id": "fe4fdddb5c65043a5f6ff9ecaa7a91bb",
  "rooms": [
    {
      "authored": {
        "centre": [
          29,
          -45
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          29,
          -45,
          0
        ]
      },
      "key": "mume:5583725",
      "map_id": "74",
      "mmapper_cell": [
        29,
        -45,
        0
      ],
      "name": "Entranceway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "8c461236",
    "client_version": "0.4.3",
    "world_key": "",
    "received_at": "2026-12-27T12:32:41.401Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about (45, 21, 180) and looks north (heading 0), tilted about 46° down, with a 40° field of view. The player Kwadir stands in Entranceway (map 74), which is the viewed room. The view is from above and behind, looking across the room toward its northern side.

**2. What is drawn:**
- **Ground:** Large square flagstones in warm grey-brown, with a lit, dim cave-hall look. The floor runs across the whole lower and middle of the picture.
- **North (far, top):** A stone wall with a dark arched doorway and a carved stone pillar on the left (around x 855, y 380). Above it is a raised brown-roofed block, which may be a building or wall section.
- **Centre:** A dark circular stone ring, possibly a well or fountain, near the bottom middle. The text panel says the grey stone fountain is missing, so this may be a stand-in or a different prop.
- **Figures:** Bimbadur (blue label) with a cyan selection ring; Mountain mule with a cyan ring; two Dwarven cityguards with orange rings. Labels are drawn above each figure.
- **Lights:** Torches or braziers along the bottom edge and a small lamp near the lower right.
- **Right side:** Tall stone columns or pillars.
- **Overlay:** The HUD shows Kwadir at full health (67/67) and Bimbadur as "healthy", so no wound bar or wound icon is visible on the figures.

**3. What looks wrong against the request ("wound is gone already but icon remains"):**
- I cannot see a wound icon over Bimbadur or any other figure in the 3D view, so the leftover icon is not clearly visible. The only candidate is the orange ring under the stone block at the top (around x 935, y 420), which may be a marker, but I cannot confirm it is a wound icon.
- The fountain is labelled as missing in the room text, but a stone ring appears in the middle of the floor.

Also seen: the orange rings may be selection or target markers, not wound icons.

**4. Likely target:** The request most likely points at a status or wound icon on Bimbadur or the nearby group, in Entranceway (map 74). Confidence is low (about 40%), because the picture shows no clear wound icon. The fountain mismatch is a weaker second candidate, at about 20%.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- When the game says a wound is gone, or stops listing it, its icon leaves the player's status row and every card at once.
- An icon stays only while the game still says so; what ends each wound icon is named here with its line in the session log.
- `status_icons` checks: a recorded wound and its end, replayed, leave no icon (`tests/effects_strip_smoke.gd` or the smoke the worker names).

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1577.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Cause and fix

Which icon: the ringed wounds icon in the trouble column at the right edge, on the reporter's own character (not bleeding). The report came from another player's client; our session log is not theirs and shows no wound, and that client's log is not here. So the line or stat that began the wound cannot be quoted. Their transcript in the report shows band answered by 'You don't have any wounds to bind.' just before it. Two causes in the code: (1) no rule in indemma-libs read that line, so MMapper kept the wounds; (2) the HUD kept its own copy of the last stat's wounds, which nothing ended, and preferred it to MMapper's list. Fix: the copy is removed, and the line now drops every unbound wound and the bleeding. Not settled: whether that wound was unbound (fixed) or bound. A log of 2019-09-27 has a stat right after this line still listing two wounds '(bound up)', so a bound wound stays until the next stat; no line for its healing is known. Needs indemma-libs branch fix/no-wounds-to-bind-1227 @ 7f1b952b1d68 in the build. Tests: effects_strip_smoke wound_icon_goes_with_the_wound; TestCombatLines woundTendedTest; TestFrontend charWoundsTest.

## Independent review 2026-12-27 · 33ab6f500296 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 33ab6f500296
- verdict: land
- check: effects_strip_smoke, effect_bubbles_smoke
- remaining: visual acceptance / picture check; core/MMapper rebuild and pin bump with indemma-libs:7f1b952b1d; bound wounds remain until next stat
- source: <storage>/reviews-1227/review-status-icons.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · indemma-libs:7f1b952b1d68 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: indemma-libs:7f1b952b1d68
- verdict: land
- check: indemma-libs:TestCombatLines, indemma-libs:TestFrontend
- remaining: core/MMapper rebuild and pin bump; visual acceptance / picture check; bound wounds remain until next stat
- source: <storage>/reviews-1227/review-status-icons.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
