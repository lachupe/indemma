---
id: "FEAT.726"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.726 — High view: a setting for the camera on the move, with a resting height and a moving height
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Request and proposal 2026-12-22

The user: 'high view. Actually third person is way better in exactly handling of the moving or running camera. Somehow I am never satisfied with the height. ... It zooms out too much. Do we have a setting for that? In the global menu?' Today there is none; a run goes to size 68.6 whatever the own zoom (3.3 times from 21). Proposal, not decided: Settings > Camera & View > 'Moving camera in the high view': My two heights (default; the wheel sets the resting or the moving height, whichever is active), One height, Out a little (1.25 times), Frame the route (as today). Trial: resting 26, moving 21. Waits for the user's answer. FEAT.309 left the high view open ('ask'). Study: <storage>/topics/ux-review-1221/camera-study.md
