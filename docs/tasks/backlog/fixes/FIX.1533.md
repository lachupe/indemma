---
id: "FIX.1533"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "FIX.1535, 1533: Tharbad bridge from below, north exit"
requests: ["fcedda06da91aff3b030b51f07eef0e8"]
verification: {"scenario": "Under every bridge look the way out in the bridge's end is in sight from the room below; at 11595 the opening stands on the pier's face"}
topic_plan: "self"
fast_check: "tests/cave_mouths_smoke.gd"
deep_check: "the same test on the real map (map tier)"
review: {"reviewer": "fresh Opus agent ae1f98930e2194058", "model": "opus", "day": "2026-12-23", "sha": "8d4a8fe28cb3", "verdict": "land", "check": ["cave_mouths_smoke"], "source": "storage/topics/stabilize-1223/review-FIX.1533.md", "topic": {}, "recorded_by": "26d77c52-2f2b-4d5e-add6-d10774e65f63"}
implementers: ["26d77c52-2f2b-4d5e-add6-d10774e65f63", "FIX.1535, 1533: Tharbad bridge from below, north exit", "fix-1535-1533 Greyflood bridge"]
stage: "handed-over"
branch: "fix/1533-pier-off-exit-1223@1013ba799f560dfaf85a21dfbad02fb7f888a123"
worktree: "gifted-bohr-e1074d"
stage_note: "Ready for the coordinator. Gate and handover_check pass on arch. No bake."
assignment: {"session": "26d77c52-2f2b-4d5e-add6-d10774e65f63", "name": "FIX.1535, 1533: Tharbad bridge from below, north exit", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "gifted-bohr-e1074d", "branch": "fix/1533-pier-off-exit-1223@1013ba799f560dfaf85a21dfbad02fb7f888a123", "started": "2026-12-23T18:20:12Z"}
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
