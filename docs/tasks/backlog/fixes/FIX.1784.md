---
id: "FIX.1784"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "14190 and 118520, flames on the torches"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "prop_prefabs_smoke"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "b7046d233edb 2026-12-27"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1784 — The flame of a wall torch burns beside the torch, not on it: cave rooms 14190 and 118520
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every hung torch or lamp of the shell rooms has its flame on its head; no flame without its torch, no torch meant to burn without a flame.

Capture rooms: 14190, 118520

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

2026-12-26, Bugfixing, seen in /home/aza/mume/storage/rented/results/fix-1708c-cut-with-the-rock-1226-1226-053429-2407030/before: t14190_270 has both flames beside their torch heads; t118520_180 shows a flame with no torch near it, and t118520_0 a torch without a flame. Older than FIX.1708 (same with its cut disabled). Cause unknown. Verify: each hung torch's flame stands on its head, counted over the shell rooms, and the four views above.

## Independent review 2026-12-26 · ac0171938617 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ac0171938617
- verdict: hold
- check: props_smoke, test_props_unlit.py
- remaining: 15 empty holders must be drawn; 12244, 98907, 18577, 22467 out
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 598ca39fed7a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 598ca39fed7a
- verdict: hold
- check: test_props_unlit.py, props_unlit_drawn_smoke
- remaining: camp fires whose words do not say they burn; pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 32c2cc8ccdc2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 32c2cc8ccdc2
- verdict: hold
- check: test_props_unlit.py, props_unlit_drawn_smoke
- remaining: a cold camp fire may be drawn with a burning model: tag the models by state
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · ff462a65b175 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ff462a65b175
- verdict: land
- check: props_unlit_drawn_smoke, props_smoke
- remaining: needs the bake; look at 5095's empty holder and cold camp fires after it
- source: storage/topics/bugfixing-1224b/review-independent-1784.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 6a7ddcd104d9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 6a7ddcd104d9
- verdict: land
- check: test_props_unlit.py
- remaining: look at 118601 and 38150 after the bake; two painted ember patches stay on the furnace
- source: storage/topics/bugfixing-1224b/review-independent-57.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## room_lamps_smoke 103155

Green on main, red on the second batch, and expected until the bake: FIX.1929 (af8832b891) writes a torch lamp for 103155 into readings_light.json (its words: 'A few torches flare in the brackets'), and the game reads the baked look, which does not hold it yet. Must be green after the bake (steps that write rooms.json.gz).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
