---
id: "FEAT.44"
kind: "feature"
status: "done"
priority: "P3"
area: "hud/combat"
legacy_id: "FEAT.44"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.44 — Bleeding: the wounds line moves out of the Log into the combat view
## Goal and scope

The user, 2026-10-15, reviewing their Powwow warrior setup (`/home/db/mume/powwow`, `m` and `pow/`) for Indemma. Their starter aliases are in the Core profile files in the user folder (aliases.txt, vars.txt, bindings.txt, gags.txt).

Powwow gagged "You wish that your wounds would stop BLEEDING so much!". The user: "we can add the BLEEDING thing to
the combat screen instead". Show bleeding in the combat view / player frame and keep the line out of the Log.
Related: 7.10 bleeding animation.

## Acceptance

- Bleeding shows in the combat view; the line no longer needs reading in the Log.

## Validation

To be set by the implementer.

## Decisions and evidence

- 2026-10-15, the user, after the first build (branch claude/tells-groups-logs, reverted there; MMapper's commit
  dropped from claude/hand-raised): "I dont think it should show that word. Its actually just about taking a lot of
  damage, not about actual wounds bleeding i think. Do nothing atm, keep message in log." Parked: the line stays in
  the Log at MMapper's default 3 (`d.s.bleed_you`); no "Bleeding" word is added.
- Evidence kept for later: MMapper already reads "You wish that your wounds would stop BLEEDING so much!" (577 times
  in storage/logs-survey), "You bleed from open wounds.", "You really wish that your wounds wouldn't BLEED so much!"
  and "You bleed from your many wounds." as the combat condition `bleeding` (CombatLines.cpp) and keeps a "bleeding"
  Char.Affects entry, which the client already shows as a frame icon, drops on the figure and a "Bleeding" float
  (CombatStates.HARM_WORDS, EffectBubbles). If the user is right that the line means heavy damage, those existing
  displays are worded wrongly too; a follow-up would decide that, not this record.

## Handoff / resume

Updated: 2026-10-15
Commit: none (the first build was reverted)
Implemented: nothing; parked on the user's decision
Validation: none needed
Next action: none until the user takes it up again
Blockers / unverified: what the line means in MUME (heavy damage or bleeding)
Proposed TODO / changelog text: none

Track: FEAT.419 (game messages, 2026-11-29): child of the messages track; the table of where each message shows decides it.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
