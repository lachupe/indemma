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
implementers: ["ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"]
stage: "in-progress"
branch: "fix/charmed-side-late-name-1226"
worktree: "mume3d-combat1728"
assignment: {"session": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "name": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "machine": "archalpha", "worktree": "mume3d-combat1728", "branch": "fix/charmed-side-late-name-1226", "started": "2026-12-26T01:04:42Z"}
---

# FIX.1762 — A name lost and found again in a fight must not make a charmed creature change sides
## Goal and scope

Request: findings N6 and N7 of the independent review of FIX.1728, 2026-12-25 (no user request); the user, 2026-12-26, when offered this work: "Otherwise - go on".
Outcome: sides already settled in a fight are worked out anew for a changed known side only when it differs from the side the person stands on and from the one known before. A name lost, or one that fits, changes nothing. Not covered: somebody whose side becomes known for the first time in the fight. While the orc has no known side, the known side of the troll decides, also under the player's own blow, so there is no kept side to hold; the player's next blow after the name puts it right.
Depends on: FIX.1728.

Fact and owner: fight.side, src/runtime/session/friend_rules.gd:whose

## Acceptance

- A friend's troll fights an orc, the player has hit the orc and left off: the orc's name and the troll's are lost and come back: both keep their sides each time.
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
