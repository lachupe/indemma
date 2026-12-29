---
id: "FIX.1886"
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
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1886 — A square block of earth stands along a house wall where the ground beside it is lower
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- ADR 0146 as decided: the land is level under the model's drawn footprint and a margin of one unit, rounded and eased into the slope round it. No square block with an upright face of bare earth stands beside a house wall.
- No gap or daylight under a house wall on a slope, and no floor of a house shows from outside through the ground.
- Counted over the whole map before and after (roofed rooms and mouth sockets).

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

## Found 2026-12-26 (FIX.1775)

Tharbad's docks (11597): a brown earth block, one ground point (2 units) wide and 2.6 to 4.3 high, stands along the east house wall. Cause: under_floors in src/runtime/world/frame_land.gd raises all ground within 1.5 of a roofed room to the house's floor, then it drops. It takes the whole room cell as the footprint and, on ground points 2 units apart, makes the margin a flat ring 2 wide with an upright face; ADR 0146 wants the drawn footprint, a margin of one unit, rounded and eased. 36 of 1657 roofed rooms have a ring over 0.5 above dry open ground, 10 over 2 (3956, 8032, 17950, 11562, 11561, 11559, 11497, 120175, 117704, 117720).
Pictures: storage/rented/results/fix-1770-ground-needles-1226-1226-112638-2658595/d_top.png and d_orb.png. Findings: storage/topics/bugfixing-1224b/1770-findings.md.

## Decisions and evidence

Decided by Bugfixing, 26 Dec: ease down from the floor over dry land of any level, no lift beyond the margin; water edges stay; the drawn footprint, one owner with house_pads.py; 120175 is another cause. Brief: storage/topics/bugfixing-1224b/brief-1886.md.

## Parked, 2026-12-26

Nothing of fix/1886-house-margin-1226 @ 2041d0f5f9 lands. The earth box at 11597 goes, but every form of the margin's slope makes new faces elsewhere: unbounded a 13 high pillar at 113234 and 8.5 at 103727, bounded by one storey 13.8 and 9.13 there; rooms over 1 rise from 21 to 31. The base lifts the margin at any depth, so a bound alone cannot be right. Not known: which commit removes the box at 11597. For a next try: decide the ground beside a house in the bake (frame_land.py, beside between_rooms() of FIX.1910), not in the runtime socket, and look at 11597 first after the bake of FIX.1910, which may already ease it. Notes storage/topics/bugfixing-1224b/1886-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: nothing named. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
