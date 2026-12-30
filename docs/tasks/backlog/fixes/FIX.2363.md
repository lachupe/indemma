---
id: "FIX.2363"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "4fbe9b6902", "verdict": "land", "check": ["entrance_models_smoke"], "source": "storage/topics/bugfixing-1230/review-300.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "close", "day": "2026-12-30", "source": "Bugfixing session chat, answering: May I close FIX.2361, FIX.2362, FIX.2363 and FIX.2364 without pictures?", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-30"
---

# FIX.2363 — House models in the place and room census are not drawn (In the Kiln, An abandoned hut and others)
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

## Found 2026-12-30

Request: the user, 2026-12-30: "I want them ticketed". From the red tests of package wide1229b (FIX.2357). entrance_models_smoke: place model lines drawn nowhere 32 (ceiling 0) in the gate, a room line drawn nowhere (mume:11996910 In the Kiln); check how many remain after the second bake.

## Decisions and evidence

30 Dec, measured on main a4ff71d72f, rented run main-1230-084650-1136930: green: entrance_models_smoke, place and room model lines drawn nowhere 0. Left: an independent review that the check still means the same and that the place is cured.

## Independent review 2026-12-30 · 4fbe9b6902 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 4fbe9b6902
- verdict: land
- check: entrance_models_smoke
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Decisions and evidence

30 Dec: House kit (bc410bdf) built it: 4fbe9b6902, and 008a3fef40 for In the Kiln, where only the check changed. On main. Review 300 says close. Not closed by the tool because no landed commit carries this ticket's Fixes: line; the user's word is asked.

## Closed by the user, 2026-12-30

> close

Source: Bugfixing session chat, answering: May I close FIX.2361, FIX.2362, FIX.2363 and FIX.2364 without pictures?. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
