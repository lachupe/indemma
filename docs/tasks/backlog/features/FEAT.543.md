---
id: "FEAT.543"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Log Analysis"
implementers: ["Log Analysis", "log-analysis"]
stage: "handed-over"
branch: "indemma-libs:feat/543-sun-cast-quality-1225@d9e5d74"
worktree: "mume3d"
stage_note: "indemma-libs 37/37 ctest passed, fresh indemma-reviewer verdict LAND @ d9e5d74; ready for coordinator."
assignment: {"session": "log-analysis", "name": "Log Analysis", "machine": "archalpha", "worktree": "mume3d", "branch": "indemma-libs:feat/543-sun-cast-quality-1225@d9e5d74", "started": "2026-12-26T09:22:09Z"}
---

# FEAT.543 — MMapper marks the sun's casts: quality sun on 'Struggling against the Yellow Face' started and 'The cruel light of the sun' broken
## Goal and scope

MMapper (indemma-libs `mumetext/src/mumetext/CombatLines.cpp`) reads the player's own cast start "Struggling against
the Yellow Face, you try to concentrate..." and the break "The cruel light of the sun made you lose your
concentration!" as ordinary `cast` `started` / `broken` events; nothing marks them. It should send `quality` `sun` on
both, documented in the spec's `MMapper.Combat.Event` section. Indemma already reads it (`CombatFeed.strained()`,
`SUN_STUB_UNTIL`) into the `strained` fact of `FxPlayer.sounded` (FEAT.542); until this lands `strained` is false.

Fact and owner: the event is MMapper's (`MMapper.Combat.Event` `quality`); its Indemma reader is `CombatFeed.strained()`.

## Acceptance

- Both lines arrive with `quality` `sun`; the other start and break lines keep theirs; a test in TestCombatLines.

## Validation

MMapper's TestCombatLines; Indemma `tests/spell_sounds_smoke.gd` strained_checks() already holds the client side.

## Decisions and evidence

Found while building FEAT.542 (2026-12-06): the client may not read line text in fx or combat code.

## Handoff / resume

Updated: 2026-12-06
Commit: none
Implemented: nothing
Validation: none
Next action: add the quality in CombatLines.cpp and the spec.
Blockers / unverified: none
