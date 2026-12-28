---
id: "FIX.1894"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "whole-map count before and after, red test first", "visual": "the capture rooms look right"}
topic_plan: "self"
fast_check: "the named tests"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "57018b20d81e 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "dedea56489c1", "verdict": "land", "check": ["test_edges_sides.py"], "remaining": "a part only: 52 faces are model work (FIX.1933); 7 gem and 111 one-frame ways not examined; after the bake pictures of 2136 11288 113066", "source": "storage/topics/bugfixing-1224b/review-independent-30.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "57018b20d81e 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1894 — A way drawn by a model without a leaf looks open when it is shut
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every way with a door that shuts looks shut when shut and open when open, from both sides, counted over all ways drawn by a model.
- No way gets two leaves (2005/119959 and 15757/77054 have their own).
- Unfound hidden faces show nothing (2148, 2136, 17900 are hidden).

Capture rooms: 2136 116135 2147 2148 8107 8130 8346 17900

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

## Found 2026-12-26 (FIX.1782 and FIX.1795)

Four boulder ways look the same shut and open from one side: 2136 W, 2148 S, 8107 N, 17900 E. Cause: bake/edges/way_sides.py model_of() (about 418-440) hands the way to the model without asking whether that model has a leaf (bake/room_rules/model_doors.py own_leaf()); at runtime way_object.gd seats_face() puts the boulder only on the face in the model's space. 193 model-drawn ways with a shutting leaf cross two frames; only the 6 boulder ones were checked. A model family's file is picked at runtime, so own_leaf() cannot simply be asked in the bake.
Findings: storage/topics/bugfixing-1224b/1782-findings.md.

## Independent review 2026-12-26 · dedea56489c1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: dedea56489c1
- verdict: land
- check: test_edges_sides.py
- remaining: a part only: 52 faces are model work (FIX.1933); 7 gem and 111 one-frame ways not examined; after the bake pictures of 2136 11288 113066
- source: storage/topics/bugfixing-1224b/review-independent-30.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 601f7ec112 (fix/bugfixing-joint-1227s) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Second bake batch, in Bake maintenance's combined bake.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
