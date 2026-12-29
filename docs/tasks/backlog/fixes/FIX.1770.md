---
id: "FIX.1770"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "5706:270 without spikes after the bake"}
topic_plan: "self"
fast_check: "test_water_bake.py"
deep_check: "test_edges_sides.py"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1770 — Forest under the Ridge 5706 looking west: two tall boulders stand in the cave mouth and a sharp pyramid of ground stands beside it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No single raised point of ground (needle, tooth) stands beside the cave mouth of 5706 west; counted over all cave mouths of the map, wanted cliff faces unchanged. (111064 west moved to FIX.1797: another cause.)
- No boulder stands in the opening of a cave mouth that is not hidden; the barrier beside it stays. (Hidden mouths once found, 5706 west among them: FIX.1826.)

Capture rooms: 5706, 111064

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

2026-12-26, Bugfixing, seen at eye height on main d8e79d7a0e (picture /home/aza/mume/storage/rented/results/main-1226-024312-726413/pics/e5706_270.png). The boulders cover about half of the opening. The pyramid looks like the one at 111064 west (FIX.1694, picture e111064_270.png): one raised point of ground among lower ones; that they share a cause is a guess. Earlier work on this mouth: FIX.555, FIX.1061.

## Decisions and evidence

2026-12-26, from FIX.1773: not a water bank; 5706 west is a tooth off a cliff face at height point (5488,2052).

## Independent review 2026-12-26 · 8e872983da0f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 8e872983da0f
- verdict: hold
- check: test_side_small.py
- remaining: the barrier beside the opening stays; secret mouths left out; needles A and B
- source: storage/topics/bugfixing-1224b/review-independent-1770.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 8073cb74a699 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 8073cb74a699
- verdict: land
- check: test_mouth_land.py, test_side_pieces.py
- remaining: size() with top - sill; facts row wayin.seat; pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1770.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 770f8925f49f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 770f8925f49f
- verdict: land
- check: test_mouth_land.py, test_side_pieces.py
- remaining: needs the bake; then look at 111644 N 8567 N 12979 E 16612 W
- source: storage/topics/bugfixing-1224b/review-independent-1775.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
