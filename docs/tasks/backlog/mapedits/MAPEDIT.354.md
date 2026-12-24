---
id: "MAPEDIT.354"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "84718dfee92137e044f1098d7e28686c"
requested_at: "2026-11-07T00:31:25Z"
landed: "0b5f16233bb8 2026-12-19"
visual_proof: {"landed": "0b5f16233bb8 2026-12-19", "scope": "e0bd1aebdaca2b8d0d4c675f1b4640376d20142a70b3f927edf915aa9a0054af", "cameras": [], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-overview.png", "<keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: a ruined settlement enclosed by outer stone walls with palisades and gate towers is visible on all sides (120599-play-south, 120599-close, 120599-overview)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.354 — and turns out its some ruins of some village or even town

## Request and captured context

```json
{
  "context": {
    "current_room": "120599",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120599"
  },
  "created_at": "2026-11-07T00:31:25Z",
  "description": "and turns out its some ruins of some village or even town",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "84718dfee92137e044f1098d7e28686c",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -117
        ],
        "frame": "space:entrance-to-the-ruins",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:entrance-to-the-ruins",
        "position": [
          217,
          -117,
          0
        ]
      },
      "key": "mume:16717939",
      "map_id": "120599",
      "mmapper_cell": [
        217,
        -117,
        0
      ],
      "name": "Entrance to the Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:31:30.427Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Entrance-to-the-ruins drawn as an instance with the village icon (ruined settlement); a ruined-village model is wanted (model request). Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> Ruins - yes. But outer walls are also missing, same as in grey havens

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

Not mine: the user's words are about the missing outer walls of the ruined town (as at the Grey Havens), the village-wall worker's scope. Left in fixing.

Capture rooms: 120599

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_greenway.json

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-overview.png
- <keep>/finds/after-pictures/MAPEDIT.354/2026-12-24-120599-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
