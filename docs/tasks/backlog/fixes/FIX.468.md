---
id: "FIX.468"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.468 — Hunger lost and Hungry notices shown together
## Goal and scope

"Hunger lost" and "Hungry" showed together after the void. Evidence: storage-notes/live-checks-2026-11-12/ (arch, the ThinkPad live checks with Idwar on main 223cde48a) 41-after-void-look.png.

Owned: src/runtime/hud/effect_notices.gd, src/runtime/session/char_needs.gd (KEYS), tests/hud_lower_right_smoke.gd.

## Acceptance

- The change-notice stream makes no gained/refreshed/lost line for an effect whose table entry is a need (affects.json
  `flag` hungry or thirsty); the needs' own state (MMapper.Char.Needs) is the one voice for hunger and thirst.

## Validation

tests/hud_lower_right_smoke.gd. Live re-check: get hungry, idle into the void, return: no "Hunger lost".

## Decisions and evidence

- Cause: MMapper's effects list carried "hunger" and a later list (after the void's `stat`) dropped it while the needs
  still said hungry; EffectNotices announced the drop.
- Decided by Fable, 2026-11-12: filter at the one point notices are made, by the table's need marking. Follow-up at
  the source: FIX.473 (MMapper stops carrying needs in the effects list).

## Handoff / resume

Updated: 2026-11-12 (ThinkPad liveworld worker)
Commit: fix/live-world-state-1112
Next action: live re-check.
Blockers / unverified: no live test.

Track: FEAT.419 (game messages, 2026-11-29): child of the messages track; the table of where each message shows decides it.

Note 2026-11-29: the lower-right strip (FEAT.412) and the table (FEAT.419) keep this rule: needs are voiced by MMapper.Char.Needs only.
