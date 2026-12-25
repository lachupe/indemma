---
id: "FIX.1598"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the way in stands on the pond bed under the surface at 3166 east"}
topic_plan: "self"
fast_check: "cave_mouths_smoke"
deep_check: "pictures after the bake"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "me-1598-pond"]
landed: "fb7375b9462f 2026-12-24"
landed_work: "bb2bcc57de04"
review: {"reviewer": "wave 2 reviewer (fresh read-only agent)", "model": "Opus 5.6", "day": "2026-12-24", "sha": "a6ac31c8d48e", "verdict": "land", "check": ["test_wayin_drawn.py", "cave_mouths_smoke"], "remaining": "The review was ordered by the ticket's lead session; the reviewer wrote none of the code. Pictures of 3157 N, 3166 E and 14674 E after the bake; the secret leaf 18161 N stands at the water level (follow-up). After the review one line changed: the height goes through Placement (c8be64efc7), read by the lead.", "source": "reports/review-wave2.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "fb7375b9462f 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1598 — A way in from an underwater room stands on the pond's surface instead of under it (3166 east)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A way in that leaves an underwater room stands on the pond's bed, under the surface (3166 east, 3157 north, 18161 north, 14674 east).
- No way in from a dry room moves.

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

## Scope

From MAPEDIT.319 (Door of Inside a Pond stands far from its water). An underwater room's floor is its water surface (3166: floor 8.92 = pond level 8.92, bed 7.3), so the mouth of space:underwater-cavern stands on the surface though both room texts put it under water. Wanted: the portal of an underwater room has its top under the level. Read in the data of 2026-12-23, not seen drawn.

## Views

Capture rooms: 3166, 3157, 18161, 14674

## Independent review 2026-12-24 · a6ac31c8d48e · wave 2 reviewer (fresh read-only agent)

- reviewer: wave 2 reviewer (fresh read-only agent)
- model: Opus 5.6
- day: 2026-12-24
- sha: a6ac31c8d48e
- verdict: land
- check: test_wayin_drawn.py, cave_mouths_smoke
- remaining: The review was ordered by the ticket's lead session; the reviewer wrote none of the code. Pictures of 3157 N, 3166 E and 14674 E after the bake; the secret leaf 18161 N stands at the water level (follow-up). After the review one line changed: the height goes through Placement (c8be64efc7), read by the lead.
- source: reports/review-wave2.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
