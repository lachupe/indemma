---
id: "FIX.1775"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "11597 without spikes after the bake"}
topic_plan: "self"
fast_check: "test_water_bake.py"
deep_check: "test_edges_sides.py"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1775 — Tharbad's docks (11597): spikes of ground stand up at the water
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No spikes of ground stand up at the water of Tharbad's docks.

Capture rooms: 11597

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

## Decisions and evidence

2026-12-26, seen by a worker on FIX.1683's pictures; details and pictures at the end of storage/topics/bugfixing-1224b/1683-findings.md. I have not looked at it myself. Compare FIX.1770 and FIX.1694 (single raised points of ground).

## Decisions and evidence

2026-12-26, Bugfixing, from the picture straight down (storage/rented/results/fix-1770-ground-needles-1226-1226-081237-2980420/pics/d_top.png): the spikes are not raised ground but flat triangles of colour in the sand, a row of green teeth along the water line and brown shards at the foot of the walls. That they come from a weight stored per grid point is a guess.

## Independent review 2026-12-26 · 8073cb74a699 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 8073cb74a699
- verdict: hold
- check: frame_land_made_up_smoke
- remaining: H1 a new tooth at joined corners, H2 earth faces in doorways, facts row
- source: storage/topics/bugfixing-1224b/review-independent-1770.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 770f8925f49f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 770f8925f49f
- verdict: land
- check: frame_land_made_up_smoke
- remaining: after landing look at one cave shell corner in Moria
- source: storage/topics/bugfixing-1224b/review-independent-1775.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- answers: H1 H2 H3 of the earlier HOLD cured at the cause
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
