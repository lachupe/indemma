---
id: "MAPEDIT.595"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "edfc30362227235aef5a13821fc2ab7d"
requested_at: "2026-11-12T22:41:34Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.595 — is that shallow ditch that curves to the north and blocks the travel or is it a row of rocks?

## Request and captured context

```json
{
  "context": {
    "current_room": "120827",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120827"
  },
  "created_at": "2026-11-12T22:41:34Z",
  "description": "is that shallow ditch that curves to the north and blocks the travel or is it a row of rocks?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "edfc30362227235aef5a13821fc2ab7d",
  "rooms": [
    {
      "authored": {
        "centre": [
          208.0,
          -110.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          208.0,
          -110.0,
          3.46807074546814
        ]
      },
      "key": "mume:12357056",
      "map_id": "120827",
      "mmapper_cell": [
        208,
        -110,
        0
      ],
      "name": "Abandoned Wheat Field"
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

## Triage 2026-11-14 (arch worker, intake of 11 desktop requests)

Group A, the blocker/hills class around 1204xx-1208xx (MAPEDIT.589-598): a closed side drawn as a walkable slope or rock where the
words name a cliff, thorns, thistles, a ditch or an old wall, and rooms drawn as hills that only lie along hills. These are the
samples of RC1, the blocker/hills redo (FEAT.226 round 7, branch feat/226-hills-r7 c3d54388b, coded, NOT baked or landed;
plan storage-notes/blockers/blocker-looks-plan-2026-11-12.md). Owner: that track, not a mapedit batch. Do not hand-fix these rooms;
verify each one against its words after feat/226-hills-r7 lands, and only what it leaves wrong becomes a hand fix.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

One part belongs to FIX.375; see its note of 2026-12-21.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 49154fa128, a hand line lays the ditch; FIX.375 landed too. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
