---
id: "FEAT.581"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.581 — Spell sound touches on the buses: Elbereth cry, black breath ducking, darkness dulling, hold's silence
## Goal and scope

From FEAT.532's approved list (indemma-knowledge `readings/spell-sides-2026-12-06/design-fable.md`, the user 2026-12-06:
"I love fables list!"), not built with the spell one-shots because each needs a bus effect or a rule over time:
the Elbereth cry on a dispel evil's impact (at most one per 8 s per caster), black breath ducking ambience and music
3 dB for 2 s, darkness dulling the highs for 2 s, hold's clicks then half a second of near silence. Owner: the
`sound.world_source` row's `SpellSounds`; the ducking through `SoundMix`.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
