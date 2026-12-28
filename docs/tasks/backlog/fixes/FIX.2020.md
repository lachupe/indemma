---
id: "FIX.2020"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "fe8bb962aa82 2026-12-28"
landed_work: "d67747a9cbe6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "320e2edaaf47", "verdict": "land", "check": ["test_building_fronts.py"], "remaining": "the bake: rules_build_smoke green on 118836 east, no other front moved", "source": "storage/topics/bugfixing-1224b/review-independent-68.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "fe8bb962aa82 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2020 — rules_build_smoke is red: two portal models float with no foot (Circle under the Black Trees 8.5, Tree Village 4.2) and one stands on water (Guardroom by the Covered Bridge)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- rules_build_smoke is green: no portal model floats without a foot and none stands on water; no named place gets a rule of its own.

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

## Finding

Run storage/rented/results/fix-1747-probe-1227-1227-062800-458184 (a branch on 27155dae67) and the FIX.2002 branch show the same three names and numbers, so neither branch's own change makes them; not yet run on main c7a5ea6b09 itself. Find when they began, then cure the seating (src/runtime/world/model_footing.gd or the bake's stands), not the three places. Check 3157 north too: an underwater room whose mouth keeps 10 wet points though off_water() accepts only 0.

## Finding

The same reds were seen on a774a1a1a7 (second bake batch, before the FIX.2002 change).

## Independent review 2026-12-27 · 320e2edaaf47 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 320e2edaaf47
- verdict: land
- check: test_building_fronts.py
- remaining: the bake: rules_build_smoke green on 118836 east, no other front moved
- source: storage/topics/bugfixing-1224b/review-independent-68.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
