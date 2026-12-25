---
id: "FIX.1728"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"
verification: {"scenario": "crowd_smoke charmed_beside_its_owner: the troll keeps our side 11 s after the last blow, and stands with the ally when the player only watches"}
topic_plan: "self"
fast_check: "tests/crowd_smoke.gd"
deep_check: "friend_sides_smoke, friends_fight_smoke, combat_smoke, fight_wells_smoke"
review: {"reviewer": "indemma-reviewer (fresh context, looks after its HOLD)", "model": "opus", "day": "2026-12-25", "sha": "e1ef9a205502", "verdict": "land", "check": ["crowd_smoke"], "source": "storage/topics/crowd-review-1224/review-1728.md", "topic": {}, "recorded_by": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"}
implementers: ["ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"]
stage: "handed-over"
branch: "fix/1728-charmed-keeps-side@e1ef9a205502283a5c666f6a2821ea26887ba5c0"
worktree: "mume3d-combat1728"
stage_note: "Known and left: a known side that changes after the company's blow ran out, with no known foes left in the group, works the troll's side out anew (review-1728.md N6)"
assignment: {"session": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "name": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "machine": "archalpha", "worktree": "mume3d-combat1728", "branch": "fix/1728-charmed-keeps-side@e1ef9a205502283a5c666f6a2821ea26887ba5c0", "started": "2026-12-25T22:11:30Z"}
---

# FIX.1728 — A charmed mob outside the group changes sides in a fight when the player's blow runs out
## Goal and scope

Request: finding S1 and S2 of the independent review of FEAT.756, 2026-12-25 (no user request).
Outcome: sides worked out from the company's blows, or from a blow between two whose sides are known, stay while the fight lasts. Not covered: a charmed mob and its foe alone, with nobody whose side tells them apart.
Depends on: FEAT.756 (landed).

## Acceptance

- An ungrouped ally's charmed troll fights an orc; the player hits the orc and leaves off: 11 seconds later the troll is still on our side and the orc on theirs.
- The player only watches an ally and his charmed troll fight an orc: the troll stands with the ally, also after the ally leaves off.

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

## Cause, from the review of FEAT.756, 2026-12-25

S1 and S2, read in the code. room_occupants_line.gd settle() asks by_facts() before the sides people already have. An ungrouped ally's charmed troll fights an orc; the player bashes the orc and stops: after 10 s nobody of the company is in that group of blows, the sides are worked out again and the troll changes sides; the next bash brings it back. With the player only watching, the friendly troll can stand in the enemy's line. Way out: sides worked out with the company stay while the fight lasts, and an ally's own blow settles both.

## Independent review 2026-12-25 · 0b04bfcd6f17 · indemma-reviewer (fresh context, second look after its HOLD)

- reviewer: indemma-reviewer (fresh context, second look after its HOLD)
- model: opus
- day: 2026-12-25
- sha: 0b04bfcd6f17
- verdict: land
- check: crowd_smoke
- source: storage/topics/crowd-review-1224/review-1728.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c

## Independent review 2026-12-25 · e1ef9a205502 · indemma-reviewer (fresh context, looks after its HOLD)

- reviewer: indemma-reviewer (fresh context, looks after its HOLD)
- model: opus
- day: 2026-12-25
- sha: e1ef9a205502
- verdict: land
- check: crowd_smoke
- source: storage/topics/crowd-review-1224/review-1728.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c
