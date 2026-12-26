---
id: "FIX.1762"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"
requests: ["FIX.1728"]
verification: {"scenario": "crowd_smoke sides_change_with_the_fight: names learned and lost turn nobody"}
topic_plan: "docs/plan/combat-track.md"
fast_check: "crowd_smoke"
deep_check: "friend_sides_smoke, friends_fight_smoke, combat_smoke"
review: {"reviewer": "indemma-reviewer (fresh context, second look after its HOLD)", "model": "opus", "day": "2026-12-26", "sha": "ac404d968d1d", "verdict": "land", "check": ["crowd_smoke"], "source": "storage/topics/crowd-review-1224/review-1762.md", "topic": {}, "recorded_by": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"}
implementers: ["ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"]
stage: "handed-over"
branch: "fix/charmed-side-late-name-1226@ac404d968d1dbd4c257e773c9f72f4b275448335"
worktree: "mume3d-combat1728"
stage_note: "Known and left (review-1762.md N4-N6): a creature that turns truly neutral keeps its old side for the fight; a side lost without a memory still works the group out anew"
assignment: {"session": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "name": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "machine": "archalpha", "worktree": "mume3d-combat1728", "branch": "fix/charmed-side-late-name-1226@ac404d968d1dbd4c257e773c9f72f4b275448335", "started": "2026-12-26T01:34:29Z"}
---

# FIX.1762 — A name lost and found again in a fight must not make a charmed creature change sides
## Goal and scope

Request: findings N6 and N7 of the independent review of FIX.1728, 2026-12-25 (no user request); the user, 2026-12-26, when offered this work: "Otherwise - go on".
Outcome: somebody whose name is lost in a fight keeps his last known side until the fight ends, also while the player fights along. A mark set or taken back counts at once. Sides already settled are worked out anew only for a known side that differs from the one before and from where the person stands. Not covered: somebody whose side becomes known for the first time in the fight; the sides are then worked out from what is known now, and a friend's charmed creature can go opposite until the player or a known foe of the other side strikes in that group.
Depends on: FIX.1728.

Fact and owner: fight.side, src/runtime/session/friend_rules.gd:whose

## Acceptance

- A friend's troll fights an orc, with and without its owner; the orc's name is lost while the player's blow counts, comes back after he has left off, then both names are lost and come back: both keep their sides each time.
- A friend mark moved from one stranger to the other in a fight changes their sides at once.
- Two orcs on an ally who also hit each other: the lower id stands opposite, the other on the flank.

## Validation

crowd_smoke, `sides_change_with_the_fight()`.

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

## Independent review 2026-12-26 · ac404d968d1d · indemma-reviewer (fresh context, second look after its HOLD)

- reviewer: indemma-reviewer (fresh context, second look after its HOLD)
- model: opus
- day: 2026-12-26
- sha: ac404d968d1d
- verdict: land
- check: crowd_smoke
- source: storage/topics/crowd-review-1224/review-1762.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c
