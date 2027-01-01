---
id: "FIX.2480"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["e53702553b8244253a13d4f31ac1dbec"]
review: {"reviewer": "tower reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "93308c05d483", "verdict": "land", "check": ["lane_bend_smoke"], "remaining": "run lane_bend_smoke; look at the hatch of 17856 while moving", "source": "<storage>/topics/town-reports-1231/REVIEW-tower.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
---

# FIX.2480 — Tower at the Gate 17856: the floor round the hatch flickers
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

## Request, the user in the game, 2026-12-31

17856: "flickers real bad". Pictures: keep/finds/request-pictures/REQUEST_ID.webp for each request id above; camera and room context in keep/finds/remote/records.

## Independent review 2026-12-31 · 93308c05d483 · tower reviewer (fresh)

- reviewer: tower reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: 93308c05d483
- verdict: land
- check: lane_bend_smoke
- remaining: run lane_bend_smoke; look at the hatch of 17856 while moving
- source: <storage>/topics/town-reports-1231/REVIEW-tower.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Pictures, 2027-01-01

On 731735053e (the fix, before any landing): 17856 tower top with a clean hatch, 113516 balcony with boards, 104123 courtyard still paved. Right. (storage/topics/town-reports-1231/pics-main/tower-hatch.png, balcony-113516.png, floor-104123.png)
