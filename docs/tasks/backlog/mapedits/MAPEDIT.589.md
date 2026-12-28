---
id: "MAPEDIT.589"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ba277cf3e2e9d6b492f3fadb7ffadbd4"
requested_at: "2026-11-12T22:33:51Z"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
landed: "a10ebf993df5 2026-12-25"
landed_work: "a10ebf993df5"
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "a10ebf993d", "verdict": "land", "check": ["test_word_cliffs.py"], "remaining": "bake; pictures 120416 east, 120302", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "a10ebf993df5 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.589 — this exit east should be more cliffy

## Request and captured context

```json
{
  "context": {
    "current_room": "120416",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120416"
  },
  "created_at": "2026-11-12T22:33:51Z",
  "description": "this exit east should be more cliffy",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ba277cf3e2e9d6b492f3fadb7ffadbd4",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.0,
          -96.0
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
          214.0,
          -96.0,
          1.99048912525177
        ]
      },
      "key": "mume:13376057",
      "map_id": "120416",
      "mmapper_cell": [
        214,
        -96,
        0
      ],
      "name": "Greenway"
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

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: a closed side drawn as a walkable slope where the words say cliff is the blocker/hills class (FEAT.226 round 7); verify after it lands.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the east exit is still a gentle grassy slope with scattered bushes and low rock outcrops; no cliff face stands at the east exit (120416-side-east, 120416-play-east)

Look at: room 120416, the east exit at eye height (the 120416-side-east view and east end of the trail)

Pictures:
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.589/120416-play-east.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.589/120416-side-east.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.589/120416-overview.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.589/120416-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: the east exit of 120416 is a gentle grassy slope with bushes; no cliff (120416-side-east).

## Note 2026-12-24

2026-12-24 re-fix on mapedit/refix-i-1224 @ a10ebf993d: cause, 120416 east had no hand face line. Added sides_hand mapedit589-greenway-120416-east (cliff, way up), plus word_cliffs lets hand face lines stand beside walks (needed: 120302 across has walks). Unchecked: no bake, tests or pictures (machine held). Bake: the side facts (step 3) and the land (step 5, word_cliffs) wake, and what reads them. Picture must show a cliff face rising on the east of 120416, and 120302's paths still walkable.

## Independent review 2026-12-25 · a10ebf993d · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: a10ebf993d
- verdict: land
- check: test_word_cliffs.py
- remaining: bake; pictures 120416 east, 120302
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
