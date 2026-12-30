---
id: "FIX.473"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
---

# FIX.473 — MMapper carries hunger and thirst in the effects list beside MMapper.Char.Needs: drop them there
## Goal and scope

Follow-up of FIX.468 (decided by Fable, 2026-11-12): MMapper's MMapper.Char.Affects carries "hunger" (and likely
"thirst") beside MMapper.Char.Needs, two models of one state; a later effects list dropped hunger while the needs
still said hungry. MMapper should not carry needs in the effects list at all; the client then needs no filter.

Owned (to confirm): MMapper's affects tracker (src/parser or src/frontend CharAffects*), its tests.

## Acceptance

- MMapper.Char.Affects never lists hunger or thirst; MMapper.Char.Needs alone says them.
- Then the client's EffectNotices need filter (FIX.468) can go.

## Validation

MMapper unit test on the rule; ctest.

Named checks: char_affects_smoke asserts that the affects list never carries hunger or thirst; the MMapper unit test (ctest in the MMapper checkout) asserts the same for MMapper.Char.Affects.

## Decisions and evidence

Evidence: storage-notes/live-checks-2026-11-12/41-after-void-look.png ("Hunger lost" beside "Hungry").

## Handoff / resume

Updated: 2026-11-12 (ThinkPad liveworld worker)
Next action: find where MMapper adds "hunger" to the effects list.
Blockers / unverified: none.

Track: FEAT.419 (game messages, 2026-11-29): child of the messages track; the table of where each message shows decides it.

## Handoff 2026-12-17 (old-bugs batch 7)

Still open on main: the effects list is no longer MMapper's own code but indemma-libs' CharAffectsTracker
(mumetext/src/mumetext/CharAffects.cpp), shared by the MMapper fork (submodule external/indemma-libs) and the game's
embedded core. It took "hunger" and "thirst" from `stat`'s affects list and from CombatLines' need lines
("You begin to feel hungry." UP, "You are hungry." REFRESH, "You do not feel hungry anymore." DOWN), beside CharNeedsTracker.

Fixed at the cause on a libs branch: charAffectName(), the one place an effect's names meet, gives no name for the needs, so
neither `stat` nor a line puts them among the effects; CharNeeds also ends hunger on "You do not feel hungry anymore." (its
thirst twin already did), so MMapper.Char.Needs keeps every end the effects list had. Tests: TestFrontend charAffectsTest and
the needs test; ctest 32/32 on the test machine.

indemma-libs: https://github.com/lachupe/indemma-libs fix/473-needs-not-affects-1217 bf5124d26e594e7f8de843d106badeca9a8f8b69
(based on libs main f107533). MMapper: no commit of its own; the fork takes the fix when its submodule external/indemma-libs
next follows libs main (it pins 4975322 today), the game when its sibling indemma-libs checkout does (tools/native_libs.py).

Next action: the integrator merges the libs branch into indemma-libs main. Then, in Indemma, the EffectNotices need filter
(src/runtime/hud/effect_notices.gd, the CharNeeds.KEYS check from FIX.468) goes with tests/hud_lower_right_smoke.gd's need
case, and this ticket closes.

## Review follow-up (2026-12-17)

indemma-libs fix/473-needs-not-affects-1217 @ 5464e68 (on bf5124d): CharNeedsTracker now ends thirst on "You are not thirsty
anymore." and "You feel less thirsty." as well as "You do not feel thirsty..." (the effects list's three thirst ends, CombatLines);
hunger's one old end ("You do not feel hungry anymore.") came with bf5124d. The wrong CombatLines hunger/thirst comment and the
comments the branch added are deleted; the hunger/thirst AFFECT_LINE rows stay (they still tag the lines COMBAT_AFFECT; their
names are filtered by charAffectName()). charNeedsTest covers both lines; ctest 32/32; clang-format clean.

## Reconciled 2026-12-18 (Stabilize)

Waiting (stage gate). indemma-libs fix/473-needs-not-affects-1217 @ 5464e68 was handed over 2026-12-18 11:20; the coordinator
queued it (board a62f1aac96bb): libs main fast-forwards after Indemma main is green and a quick gate against it passes. Then the client
follow-up (EffectNotices need filter, hud_lower_right_smoke need case) closes the ticket.

## Rescued 2026-12-22 (Orga)

From branch tickets/stabilize-reconcile-1218 @ 66c4af9d5f (2026-12-18): "queued by the coordinator 2026-12-18: libs main fast-forwards after Indemma main is green; then the client need filter closes it". State today: not landed. indemma-libs fix/473-needs-not-affects-1217 @ 5464e68 is 2 commits ahead of and 3 behind libs main, so a fast-forward no longer works. A trial merge (git merge-tree) has no conflict. Next: the coordinator merges it into libs main, then the client follow-up named above closes the ticket.
