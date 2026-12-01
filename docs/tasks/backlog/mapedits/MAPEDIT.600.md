---
id: "MAPEDIT.600"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "52391eb038e13502eff64e76252f4ce7"
requested_at: "2026-11-13T19:00:08Z"
---

# MAPEDIT.600 — is this rooms only exit south secret from both sides? Why is there no door?

## Request and captured context

```json
{
  "context": {
    "current_room": "3773",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3773"
  },
  "created_at": "2026-11-13T19:00:08Z",
  "description": "is this rooms only exit south secret from both sides? Why is there no door?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "52391eb038e13502eff64e76252f4ce7",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -4.0
        ],
        "frame": "space:minas-brethil",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:minas-brethil",
        "position": [
          233.0,
          -4.0,
          0.0
        ]
      },
      "key": "mume:9000210",
      "map_id": "3773",
      "mmapper_cell": [
        233,
        -4,
        0
      ],
      "name": "The Grand Hall of Red"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage 2026-11-14 (arch)

Put back (question, renderer). Answer: yes, MMapper marks the way both sides as a hidden door (3773 south and 3769 north: doorflag HIDDEN, exitflag DOOR), so the client draws it as a secret way, not as a visible door. Drawing a hidden door as a door (or a door seen once found) is a rule for how secret doors are drawn: code and the user's decision, not hand data (the opposite case, secret exits that do not hide, is FIX.492). The Grand Hall itself moved with the Courtyard (MAPEDIT.601).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: MMapper marks the way both sides as a hidden door, so it is drawn as a secret way; drawing a hidden door as a visible door is the secret-door look rule (ADR 0145 amends 0039), not hand data.

Work 2026-12-01 (Cities session): the hand entry (readings.json mume:4502522 one_sided_doors north) landed in s1201l (c1f232a4a).
The courtyard now shows a wall. The hall still shows no door: in a kit wall the bake runs a secret's wall whole on both faces.
The class fix is FIX.775 (one-sided secret in a kit wall); this ticket waits for it.
