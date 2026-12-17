---
id: "FIX.473"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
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
