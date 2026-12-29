---
id: "FIX.2000"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "before and after pictures of 115023"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e54702266c1d 2026-12-29"
landed_work: "e54702266c1d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "4cc0cfd53327", "verdict": "land", "check": ["cover_plan_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-122.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e54702266c1d 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2000 — Tall grass ground draws fewer and shorter blades than meadow, so overgrown rooms read short
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A room whose ground is tall grass (115023) reads as taller and at least as dense as a meadow room, in before and after pictures.
- Blade count and frame time of the view are measured before and after; the frame time does not rise beyond noise.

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

## Note 2026-12-27

From MAPEDIT.662 (115023): cover_plan.gd gives tall_grass half the short blades of meadow (GRASS 0.5 against 1.0) plus 80 tall clumps; all of it stands under 0.9 high. Changing it changes every tall_grass room.

## Independent review 2026-12-28 · 20d5ad4de6a9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 20d5ad4de6a9
- verdict: land
- check: cover_plan_smoke
- remaining: landing gate; Fixes trailer; the look of the user
- source: storage/topics/bugfixing-1224b/review-independent-109.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Count over the map (review 109, computed): 2326 of 19031 rooms have tall grass in their ground, 1112 of them wholly.

## Decisions and evidence

28 Dec: 2000-sheet.png is out of date. FEAT.837 (on main since nb5) changed lean, colours and least height of the same tall grass; merge main and take the pictures again before anyone judges.

## Decisions and evidence

28 Dec, a875f0537a judged by Bugfixing on 2000-sheet-nb5.png: not accepted yet. Tall blade density 80 to 180; the pictures do not show overgrown ground reading taller than a meadow and the frame time could not be resolved. New pictures and counts asked for.

## Decisions and evidence

28 Dec, judged on sheet 2000-eye-115023: more clumps (density 180) cannot be told from 80, because the view is capped at 16000 instances. Taller blades (fine_tall 0.675 to 1.215) read at once at the same clump count. Decision (Bugfixing): density stays 80, blades taller.

## Decisions and evidence

28 Dec: taller blades built, fix/2000-tall-grass-1228 @ 4cc0cfd533, look accepted (third column of the 2000-eye sheets), with the reviewer (122).

## Independent review 2026-12-28 · 4cc0cfd53327 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 4cc0cfd53327
- verdict: land
- check: cover_plan_smoke
- source: storage/topics/bugfixing-1224b/review-independent-122.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: needs a bake after all (piece_kinds.json is an input of step 8t in the manifest), so it joins fix/bugfixing-joint-1228b, not the no-bake batch.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
