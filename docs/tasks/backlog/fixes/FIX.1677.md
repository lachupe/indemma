---
id: "FIX.1677"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no double-sided model is drawn with a negative scale"}
topic_plan: "self"
fast_check: "stairs_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "fbb5442bd16e 2026-12-25"
landed_work: "fbb5442bd16e"
review: {"reviewer": "Bugfixing", "day": "2026-12-25", "sha": "fbb5442bd16e", "verdict": "land", "check": ["stairs_smoke", "model_levels_smoke"], "source": "storage/topics/bugfixing-1223/b6-1677-findings.md; whole diff read by Bugfixing 2026-12-24, gate storage/topics/bugfixing-1224b/gate-1677.log", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "fbb5442bd16e 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1677 — Stairs and slopes going down, and the left-turning causeway corner, are lit from the wrong side: a mirrored double-sided model has its normals turned inward
## Goal and scope

Request: found by the review of FIX.1671, 2026-12-24 (storage/topics/bugfixing-1223/review-1671.md); not asked for by the user.
Outcome: a model the client draws mirrored is lit like an unmirrored one, by one rule wherever a double-sided model is mirrored.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Down flights, down slopes and the left-turning causeway corner are drawn without a negative scale on a double-sided model; a test fails without the fix.
- Every other place in the client that gives a drawn model a negative scale is named: repaired, or safe with the reason.
- The stairs stand where they stood; walking on them is unchanged. The ways drawn by the rule are counted.

Cause, from the engine's source (4.7.2): scene_forward_clustered.glsl:1263-1267 negates the normal of a back face when culling is off and does not correct for a mirrored instance; renderer_geometry_instance.cpp:69 only picks the cull variant. room_ways_builder.gd way_model (flights and slopes, z scale -1 when down) and bridge_model.gd make_corner. Upper bound by the review: 469 ways (181 stone stairs, 83 wood stairs, 205 rock slopes); underground stone and rock are safe through their own rock shader.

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

## Independent review 2026-12-25 · fbb5442bd16e · Bugfixing

- reviewer: Bugfixing
- day: 2026-12-25
- sha: fbb5442bd16e
- verdict: land
- check: stairs_smoke, model_levels_smoke
- source: storage/topics/bugfixing-1223/b6-1677-findings.md; whole diff read by Bugfixing 2026-12-24, gate storage/topics/bugfixing-1224b/gate-1677.log
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
