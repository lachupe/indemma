---
id: "MAPEDIT.999"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "afef8e4cf4f0225c458075617e86c43f"
requested_at: "2026-11-18T22:23:59Z"
landed: "0b5f16233bb8 2026-12-19"
stage: "shots"
stage_note: "landed 2026-12-19: its rooms changed in the package of FIX.797 (tied feed); next: tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# MAPEDIT.999 — ok, i got it. to the east is actually a literal rockspire, we need to replace the model

## Request and captured context

```json
{
  "context": {
    "current_room": "115363",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115363"
  },
  "created_at": "2026-11-18T22:23:59Z",
  "description": "ok, i got it. to the east is actually a literal rockspire, we need to replace the model",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "afef8e4cf4f0225c458075617e86c43f",
  "rooms": [
    {
      "authored": {
        "centre": [
          516,
          -152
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
          516,
          -152,
          1.8325434923172
        ]
      },
      "key": "mume:5892487",
      "map_id": "115363",
      "mmapper_cell": [
        516,
        -152,
        0
      ],
      "name": "Stone Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:24:05.019Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (spirecastle, 2026-11-19): space:rough-cavern at Stone Bridge 115363 east is drawn as the Dol_Guldur_Rockspire model (black needle, 30 m, flat top, gate at its foot toward the bridge) in place of the dark keep icon (entrance_dark_keep), footprint 0.8 x 0.75 cells at the same spot; the model is kept high-poly as installed (the user, no decimation, no LOD swap). Its top has a flat platform about 3.5 m across at 29 m with a square hatch and iron rings: nothing is placed on it. Room 115618 ("levelled platform with iron rings and a hatch") may later become the room on the spire's top. Undo: drop the `model` of space:rough-cavern (tools/place_by_hand/fix10.json and data/overlays/layout_hand.json). Visual acceptance: pending.

Capture rooms: 115363

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> East shows a doored tower/gate monolith, not a rock spire

Look at: 115363 east view: model should be a rock spire

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.999/115363-play-east.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.999/115363-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.999/115363-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Rockspire model placed (outcome 2026-11-19, 8de6e5185); verified 2026-11-27 failed: east of 115363 still shows a doored tower/gate monolith, not a rock spire. Owner: other: special-place models (Dol Guldur). Table: docs/tasks/triage-stale-1130.md.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Model plan (2026-12-11)

- Thing: `building:dol-guldur-rockspire (installed, piece m1119_dol_guldur_rockspire, assets/props/meshy-models-1119/Dol_Guldur_Rockspire.glb, unplaced)`
- Classification: READY
- Place: map room 115363 Stone Bridge (Southern Mirkwood), the rockspire to its east with the gate
- Culture: orcish / Dol Guldur (a dark-tower rock, evil place, Southern Mirkwood)
- Tone: grim, black, steep, menacing
- Existing models checked: assets.py find rockspire; request list row building:dol-guldur-rockspire (installed 2026-11-19); the piece is not drawn anywhere yet; the verification of 2026-11-27 saw a doored tower monolith instead
- Verdict: READY: place the existing rockspire model east of 115363 (30 m needle with a small rough-hewn gate in a ledge at its foot); the model is not drawn by any rule or hand line, which is the failure the verifier saw.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.
