---
id: "FIX.1763"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The same view of rooms 110 and 16749 is drawn alike on a cold and on a proven warm start"}
topic_plan: "self"
fast_check: "a smoke that compares the land materials' inputs after a warm and a cold start"
deep_check: "rented pictures of 110 and 16749, cold then warm"
landed: "57897a5a93fb 2026-12-26"
landed_work: "57897a5a93fb"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "57897a5a93fb", "verdict": "land", "check": ["kit_load_smoke"], "remaining": "landing; the short white moment at the start and the second map load are tickets of their own", "source": "storage/topics/bugfixing-1224b/review-independent-1763.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "57897a5a93fb 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1763 — Land drawn pale and without its ground pattern when the game starts with a warm shader cache
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause is named and shown by a test that is red before the cure.
- The same view of rooms 110 and 16749 is drawn alike on a cold and on a proven warm start.
- It is said whether a player's own warm start showed the fault, or only the capture runs.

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

## Evidence, 26 Dec 2026

Seen on the rented machine, main 7f443584cd. Runs that start with 'Shader warm-up: this start is proven warm (its stamp matches)' draw the outdoor land near white, without the ground pattern and the road's stones: main-1226-021100-254841 (field = room 110, tower = 16749), main-1226-011723-4062971 (all, low), fix-546-green-banks-separator-1226-1226-012923-4123291 (b1058, b10160, b106286). Cold starts draw the same land right: fix-808-one-sight-rule-1226-1226-014432-4187286 (field, tower; a branch that does not touch land colour), main-1226-001350-3360469 (cliff, hillside), mapedit-1536-deck-1226-1226-015639-59305. All in storage/rented/results. The file sets logged for 808 and main are the same. Texture memory at the end: 4107 to 4111 MB warm, 4049 MB cold. Things that are not land look alike in both. Correlation only, cause not proven: look first at what the cold pass sets or waits for on the land's materials that a proven warm start skips (src/runtime/render/shader_warmup.gd _later), and at whether it is only the capture path. Not known whether a player's own warm start shows it.

## Evidence, 26 Dec 2026

Same commit, same room, both starts (50fd103c86, room 8344, rented): run fix-1748-house-front-walk-1225-1226-022909-411082 is 'proven warm' and draws the ground white (w8344-eyes, w8344-above, partly n17760-eyes); run fix-1748-house-front-walk-1225-1226-030703-1092271 is a cold start (no such line) and draws it grey with its normal look (w8344-above). In the warm run all 372 shader kinds are bound after the view instead of before it. So the code and the data are ruled out as the difference. Not ruled out: memory (free memory fell to 594 MB in the warm run, 1348 MB in the cold one, but 425 MB in a cold run that drew right, fix-808-...-030015-1003001).

## Independent review 2026-12-26 · 57897a5a93fb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 57897a5a93fb
- verdict: land
- check: kit_load_smoke
- remaining: landing; the short white moment at the start and the second map load are tickets of their own
- source: storage/topics/bugfixing-1224b/review-independent-1763.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26: landed on main 3b83385ff3 (04:57), changelog line in. In v0.4.0 and v0.4.1 the fault is still there; a patch release was proposed to the user, no answer yet. A start by hand was not recorded, the proof is scripted warm starts.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
