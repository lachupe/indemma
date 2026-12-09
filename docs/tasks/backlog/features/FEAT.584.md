---
id: "FEAT.584"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.584 — Skill sounds: bash, kick, backstab, rescue, track and the other skills sound when used, on you and on others
## Goal and scope

The user, 2026-12-09 (verbatim): "We need sounds for skills, for riding, for walking (on different terrain), echo for
that etc."

Parent: [FEAT.454](FEAT.454.md); riding and walking are FEAT.550, the echo FEAT.552. This is the skills: each skill
used in sight sounds from the one who uses it (bash a heavy shield slam, kick a thud, backstab a quick blade, rescue a
shout, track, hide and sneak a soft rustle, pick a lock, shoot a bow and its arrow landing, flee), failed or landed.
Sources of the events (ADR 0272: no game text in src/runtime/audio): typed skill events from mumetext (indemma-libs);
where a skill has no typed event yet it is added there first and wired end to end. Plays on ShotVoices like the
fight sounds; one catalogue row per skill with a fallback row for any skill.

Fact and owner: extends sound.world_source (FightSounds) or a new owner beside it, decided when built.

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
