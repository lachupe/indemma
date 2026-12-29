---
id: "FIX.1917"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in a test and in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "24358a58e6d7 2026-12-29"
landed_work: "72fa9de07a60"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "74fcc2ee8c5d", "verdict": "land", "check": ["kit_box_piece_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-145.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "24358a58e6d7 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1917 — Roof terraces, tower tops and wall walks have bare edges where the words name a railing, parapet or battlements (117647, 117951, 18807, 18813, 120177)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No boulders or bushes stand on the planks of a roof terrace (117647, 117951, 18807, 120177).
- Bare edges carry the parapet, railing or battlements their words name, else a low edge; exits stay open. Counted over the map.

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

From FIX.1791 (storage/topics/bugfixing-1224b/1791-findings.md). Four rules are missing: (1) a built open room over another room gets no parapet (kit_face.py room_face(): open_place() asks for CITY terrain); (2) the side words do not read 'parapet', 'battlements', 'crenellations'; (3) a railing named without a direction lays one side only (117647 'a round floor with a stone railing'); (4) 'walls here rise high above the landing' (117951) raises no wall. 18813: 'The battlements stand as high as four feet and run along all the walls'. 120177 names none. Exits never get one.

## Finding

2026-12-27, seen in main (release 0.4.3, c7a5ea6b09): the closed sides of these roof terraces now carry boulders and bushes standing on the planks (117647, 117951, 18807, 120177; 1791's natural bank at the terrace's own floor). A terrace on a building must never get a natural bank: a built open room over another room takes a parapet or railing by its words, else a plain low edge. Pictures: storage/topics/bugfixing-1224b/seen-main-c7a5/t1791-*-orb.png. Count the case over the map first.

## Cause and rule

Cause: lay_all() takes the built rooms from the land pass, which holds no framed room, so FIX.1791's rule for roof sides never fired in a bake (18 sides still carry rock). Rule: 66 rooms over another room, 93 sides with natural pieces; the edge their words name, else a low edge; battlements.py is the one owner. Table: storage/topics/bugfixing-1224b/1917-findings.md.

## Independent review 2026-12-27 · 4eab28da5984 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 4eab28da5984
- verdict: hold
- check: test_built_frames.py
- remaining: declare the import; 115519 by its name; 4033 e w; 22026 n, 22027 n e
- source: storage/topics/bugfixing-1224b/review-independent-69.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · f5c15c6285bb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: f5c15c6285bb
- verdict: land
- check: test_bake_folders.py
- remaining: after the third batch's bake: 22026 n, 22027 n/e, 4033, 115519 n/s, 115013 and the ground sides listed in the review; count the changed ground side pieces
- source: storage/topics/bugfixing-1224b/review-independent-72.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: 115013, 115519 north and 4033 hold; 22026 north and 22027 east show one smooth grey slab, being looked into (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/1917_*.png).

## Decisions and evidence

- 2026-12-28, the Bugfixing main session, from the words of 22026, 22027, 22041 (a broad walk with a path on top, a wide view, no battlements named): the city wall of Caras Galadhon keeps its turf crest; the plain low edge is only for places that give none.

## Decisions and evidence

28 Dec, decided by the bug fixing session: plain_box repeats the wall's own module cut to height (the wall textures are per-model unwraps, so a shared scale does not exist); no turf on the field_wall rooms 22025, 22036-22039, 22522-22524, the ruling covers only Caras Galadhon's wall. Baked half: fix/1917-walk-crest-1228 @ c855fe6ace.

## Decisions and evidence

28 Dec, client half c3424cb994 accepted by Bugfixing on 1917-sheet-after.png (22026 n, 22027 e, 4033 without slits); in review 117. The turf crest (fix/1917-walk-crest-1228) waits for a bake.

## Independent review 2026-12-28 · c3424cb99478 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: c3424cb99478
- verdict: hold
- check: kit_box_piece_smoke
- remaining: unseen box shape still prepared; first build of the cut module not measured; turf crest waits for a bake
- source: storage/topics/bugfixing-1224b/review-independent-117.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-29 · 74fcc2ee8c5d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 74fcc2ee8c5d
- verdict: land
- check: kit_box_piece_smoke
- source: storage/topics/bugfixing-1224b/review-independent-145.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
