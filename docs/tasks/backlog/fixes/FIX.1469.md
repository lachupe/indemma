---
id: "FIX.1469"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "wall plinths, courses and tops at 5616, 119746, 103155, 2217 and 110143 run unbroken, on Low too"}
topic_plan: "self"
fast_check: "a check of open joints in the wall models"
deep_check: "landing gate and pictures"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "4df3957dd453 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1469 — Comb-like torn edges on stone wall tops and courses (5616, 119746, 103155)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Stone wall tops and courses at 5616, 119746 and 103155 show straight unbroken edges, no comb-like teeth.
- Walls elsewhere keep their height, openings and materials.

## Validation

Capture rooms: 5616, 119746, 103155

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

## Note 2026-12-24

Cause: the mannish wall, wall-half and wall-buttress models held plinth and coping as about 130 loose stones with open joints (comb teeth at top, mid-height, foot). Change: tools/meshy/solid_bands.py rebuilds them as unbroken bands; wallkits pack published (store c4796f4a); branch fix/1469-torn-wall-edges-1224 @ 0234602299. Not handed over: unrun are covering tests, gate, Godot import, in-game look and screenshots. Still to do when Godot is open: regenerate data/render/model_stand_ins.json (tools/model_stand_ins.gd; its test fails until then), rebuild the Low texture variants of the three models (tools/meshy/texture_variants.py; Low still shows the comb), world manifest hashes follow at the next bake.

## Decisions and evidence

28 Dec, Bugfixing: seen in 0.5.1 inside the Mayor's Office 2217 and 110143 too (2208-sheet.png). The repair of 24 Dec (0234602299) was never handed over and its worktree is gone; House kit asked whether it touches these models, else Bugfixing takes it over.

## Decisions and evidence

28 Dec: look accepted by Bugfixing on storage/topics/bugfixing-1224b/1469-before-after.png (software render, not the game): bands whole, joints read as cut stone, slits through the panels closed. Branch fix/1469-wall-bands-1228 @ 453bedc10c holds the tool only. Prepared as one set with FIX.1681 and FIX.1922 (eight files). The store push waits for the user's word on replacing the three models there; game pictures still owed.

## Decisions and evidence

28 Dec, the user, asked whether our finished set may replace the three unfinished wall models of 24 Dec in the shared store: "Yes, please, replace". One set of eight files for FIX.1469, 1681 and 1922, branch fix/1469-wall-bands-1228.

## Independent review 2026-12-28 · a9eb107abf0b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: a9eb107abf0b
- verdict: land
- check: test_wall_kit_culling.py
- source: storage/topics/bugfixing-1224b/review-independent-131.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Verification 2026-12-29: failed

The landing 7faf72b0cd28 names it in a `Fixes:` trailer, but its rooms (103155 119746 5616) printed the same before and after the package (tools/room_changes.py show FIX.1469): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

2026-12-29, Bugfixing: the automatic verification failed only because it compares baked room rows. This cure changes how the client draws (or a wall model), so those rows cannot change. It was judged by an independent review and by tests or pictures before landing in 7faf72b0cd (storage/topics/bugfixing-1224b).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
