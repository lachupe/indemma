---
id: "FIX.1925"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1925 — Doors in rooms narrower or wider than a cell are squeezed or stretched with the room (112185 south)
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

## Cause (study of 2026-12-26)

src/runtime local_space_root.gd unstretch_by() undoes the room's stretch for props, mobs and posts, not for way leaves: 66 leaves are narrowed and 34 widened in 85 rooms. More rooms get their real size in FEAT.776. Study: storage/topics/goblin-shape/round-1226/41-picture-faults-REPORT.md (arch), pictures shots/nb1226.

## Built, not baked

Same branch @ edadf211ba: LocalSpaceRoot.unstretch_by() turns the ways back too, in rooms and house fronts; 130 leaves in 113 rooms change. way_room_size_smoke (new), exact_hand, deck_length and unknown_house smokes still to run.

## Also covers FIX.1963 (2026-12-27)

Covers the user's request MAPEDIT.1539, now FIX.1963, at Kizdin Crafts (map id 1) north: "The door to the north, it is still sticking out of the doorway" (picture <keep>/finds/request-pictures/MAPEDIT.1539.webp). Probe on the rented machine: on main the leaf is 0.8 deep (z 7.97..8.77) and stands 0.27 in front of the frame (z 7.85..8.50); with edadf211ba it is 0.4 deep (z 7.98..8.38), inside the frame. Check this room when FIX.1925 is verified.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
