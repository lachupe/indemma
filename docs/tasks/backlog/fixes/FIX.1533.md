---
id: "FIX.1533"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["fcedda06da91aff3b030b51f07eef0e8"]
verification: {"scenario": "Under every bridge look the way out in the bridge's end is in sight from the room below; at 11595 the opening stands on the pier's face"}
topic_plan: "self"
fast_check: "tests/cave_mouths_smoke.gd"
deep_check: "the same test on the real map (map tier)"
landed: "1013ba799f56 2026-12-23"
landed_work: "1013ba799f56"
review: {"reviewer": "fresh Opus agent ae1f98930e2194058", "model": "opus", "day": "2026-12-23", "sha": "8d4a8fe28cb3", "verdict": "land", "check": ["cave_mouths_smoke"], "source": "storage/topics/stabilize-1223/review-FIX.1533.md", "topic": {}, "recorded_by": "26d77c52-2f2b-4d5e-add6-d10774e65f63", "landed": "1013ba799f56 2026-12-23"}
implementers: ["26d77c52-2f2b-4d5e-add6-d10774e65f63", "FIX.1535, 1533: Tharbad bridge from below, north exit", "fix-1535-1533 Greyflood bridge"]
visual_proof: {"landed": "1013ba799f56 2026-12-23", "scope": "0298ae13f215abae724b7a39c767dc430e472e1990db1486d1dd75c19b9834c0", "cameras": ["11595|2989:-4.03:2512:358.5:-7.7"], "pictures": ["<keep>/finds/after-pictures/FIX.1533/9b1faff7358d1f70c1dad56c743a1b225ebf2cfc5af72441d10bf67db124b2ae-2026-12-24-11595-player.png", "<keep>/finds/after-pictures/FIX.1533/aeddf3f0228c9670f0cacfe9a556d43ecda04c5803421d9ec26bafe64f471200-2026-12-24-11595-side-north.png", "<keep>/finds/after-pictures/FIX.1533/139186951d20fa2921a4d8987880fc60799f502974082aea8c4d977ef1684932-2026-12-24-11595-overview.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the black arched north exit is visible in the stone bridge abutment at the waterline in 11595-side-north.png, no longer covered by the bridge"}
closed: "2026-12-24"
---

# FIX.1533 — The bridge covers the north exit at Under the Bridge (11595)
## Goal and scope

Request: the user in play, 2026-12-22: "The exit north disappeared, it is covered bz the bridge"
Outcome: the north exit is visible and passable under the bridge.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- the north exit is visible and passable under the bridge.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request

The user in play, 2026-12-22, version 0.3.0, at Under the Bridge (11595), verbatim: "The exit north disappeared, it is covered bz the bridge"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| fcedda06da91aff3b030b51f07eef0e8 | 11595 | The exit north disappeared, it is covered bz the bridge | <keep>/finds/request-pictures/fcedda06da91aff3b030b51f07eef0e8.webp |

Capture rooms: 11595

Done when: the north exit is visible and passable under the bridge.

## Note 2026-12-23

Root cause: the crack north of 11595 is the bake's abutment_opening, which CaveMouth.build_abutment_opening() drew on a face assumed BridgeAbutment.DEPTH (1.4) in from the bank. MAPEDIT.1512 (the user's own bridge choice for 11530) built the high masonry span, whose solid end stands 2.0 in from the bank, so the opening was drawn inside the pier. Cure: the opening stands on the face the drawn bridge really has at the water (BridgeFace.over(), measured on the deck's own meshes). The bridge itself is unchanged. No bake.

## Note 2026-12-23

Rooms (Godot census, 57 rooms straight under a bridge): the fix changes 11595 north only (opening 1.4 in, now 2.0 in, the pier's face); 7349 south, the only other opening in a bridge's end, stays at 1.4. Candidates the fix does not touch, where a solid bridge end and an ordinary way share a side (not looked at, no picture): 12826 W, 12833 W/E, 38154 S, 96425 N/S, 98125 W/E.

## Independent review 2026-12-23 · 8d4a8fe28cb3 · fresh Opus agent ae1f98930e2194058

- reviewer: fresh Opus agent ae1f98930e2194058
- model: opus
- day: 2026-12-23
- sha: 8d4a8fe28cb3
- verdict: land
- check: cave_mouths_smoke
- source: storage/topics/stabilize-1223/review-FIX.1533.md
- recorded_by: 26d77c52-2f2b-4d5e-add6-d10774e65f63

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1533/9b1faff7358d1f70c1dad56c743a1b225ebf2cfc5af72441d10bf67db124b2ae-2026-12-24-11595-player.png
- <keep>/finds/after-pictures/FIX.1533/aeddf3f0228c9670f0cacfe9a556d43ecda04c5803421d9ec26bafe64f471200-2026-12-24-11595-side-north.png
- <keep>/finds/after-pictures/FIX.1533/139186951d20fa2921a4d8987880fc60799f502974082aea8c4d977ef1684932-2026-12-24-11595-overview.png
