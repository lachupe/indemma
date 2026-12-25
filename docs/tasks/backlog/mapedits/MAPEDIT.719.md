---
id: "MAPEDIT.719"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bb463b0f55b5379c496c1e2cf3c9e74e"
requested_at: "2026-11-14T15:30:31Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "b446d415-911a-46d9-82ec-4f1f56cff2ff"]
landed: "f11de92fdf61 2026-12-24"
landed_work: "e9c17b066986"
asked_user: "2026-12-24 f11de92fdf61 b26470ec23c9e512 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.719 — we need a path or a valley leading to a proper icon of a village on the other side, replacing curren

## Request and captured context

```json
{
  "context": {
    "current_room": "117818",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117818"
  },
  "created_at": "2026-11-14T15:30:31Z",
  "description": "we need a path or a valley leading to a proper icon of a village on the other side, replacing current white gates one.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bb463b0f55b5379c496c1e2cf3c9e74e",
  "rooms": [
    {
      "authored": {
        "centre": [
          229,
          -60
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
          229,
          -60,
          0.48679518699646
        ]
      },
      "key": "mume:4936962",
      "map_id": "117818",
      "mmapper_cell": [
        235,
        -50,
        0
      ],
      "name": "Steep-walled Gully"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:30:39.574Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Model request: `building:village-entrance-icon` (requested, P2) in docs/model-requests.md (2026-11-15)
## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs code, not hand data. Steep-walled Gully 117818's west way into the Camp in the Rolling Hills (space:camp-in-the-rolling-hills, hut icon) is a portal from open land, and a way into a place from open ground is always drawn as the muted waymark (SpaceEntries: "into anything else a waymark", PortalIcon.build_waymark(), edge table icon waymark by rule) whatever the site's entrance says (the reading names it kind path, set_into open, conf 0.4). The user wants the gully/valley leading to the camp's own village icon: that is a rule that lets a path-kind way in from open land carry the site's icon (hut/village) at the end of a cut valley or path (land step), instead of the waymark. Left open; no site row written, since it would not change the waymark.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fcee58187 (2026-11-14) names it; branch mapedit/batch-mreq-1114 gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/batch-mreq-1114

## Model plan (2026-12-11)

- Thing: `building:village-entrance-icon`
- Classification: ALREADY-WANTED
- Place: map room 117818 Steep-walled Gully (the Road to Fornost), its west way to the Camp in the Rolling Hills
- Culture: Men of the North (a village or camp in rolling hills, Mannish)
- Tone: quiet, rural, muted
- Existing models checked: request list row building:village-entrance-icon (requested P2, MAPEDIT.719 named in it)
- Verdict: Row exists. Also needs a code rule so a way from open land is drawn as the site's own icon, not the waymark.
- Importance: P2

Waits on model: building:village-entrance-icon

## Aligned with House kit 2026-12-24

Mapedits may do it; keep off Bree's new hedge, dyke and gates.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
