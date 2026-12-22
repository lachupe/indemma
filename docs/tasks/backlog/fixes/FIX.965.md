---
id: "FIX.965"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.965 — Ambience beds play at their recorded level: bed.forest_dark and bed.mountain are too loud; level every bed to one loudness target
## Goal and scope

The user, 2026-12-06 (verbatim): "bed.forest-dark is way too loud, i think too packed with strange noise." and "bed.mountains is alos quite loud." then "And fix the level fitting i guess."

Measured: in data/audio/sound_catalogue.json every bed that has a file is at gain_db 0.0 except bed.ruin (-2) and bed.tomb (-6); tools/sound_loops.py makes the seamless loop and applies a hand `volume=` in two recipes, but measures no loudness. Each bed plays at the level of its source recording. bed.forest_dark and bed.mountain are cut from the same wind recording (windy_ambiance.ogg), a wide-band noise.

Root cause to remove: no loudness target. The one owner of a bed's level is the cut (tools/sound_loops.py) against one target measured in LUFS (integrated, and a short-term ceiling), written for every recipe including new ones; the per-recipe hand `volume=` values and the hand gain_db values that only compensate for levels are deleted. The target sits well under music and effects (a bed is felt more than heard); the number is chosen from the loudness of the music and notice files and recorded here. Wind-type beds get a gentle low-cut or low-pass where the spectrum, not the level, reads loud. A contract test forbids a bed file outside the target band (a rule over any bed, never today's numbers). Not here: removing the strange noises from forest_dark (FEAT.553).

Fact and owner: sound.bed_level (the loudness of a bed file), owner tools/sound_loops.py; new row in docs/contracts/facts.json with its drawn check.



## Acceptance

- Every bed file in the sounds pack measures within the target band (integrated LUFS) and under the short-term ceiling; bed.forest_dark and bed.mountain no longer stand out against the other beds.
- No recipe carries a hand `volume=`; no bed's gain_db compensates for its recording's level.
- The check runs in the gate over the files that exist (a missing bed file, or a machine without the sources, skips with a warning, never passes silently).

## Validation

tools/sound_loops.py run on the sources (the CC0 downloads in keep/); the loudness check; quick_gate; the user listens (FEAT.454). A machine without the keep/ sources is NO SLOT for the recut, not a pass.

## Decisions and evidence

Decided by the Sound track lead, 2026-12-06, at the user's word "fix the level fitting"; the target number is to be chosen against the music and notice files.

## Answer 2026-12-08 (Sound track lead)

The root cause was removed by 0bde49127 ("Sounds: every bed and point sound levelled to its folder's loudness by one gain", landed with feat/room-sounds-531 in nb1206v): tools/sound_loops.py measures every rendered file (EBU R128 integrated, true peak) and brings it to its folder's loudness (beds -32 LUFS, points -24, never past -1 dBTP); the per-recipe volume trims are gone; tests/test_sound_levels.py checks every shipped sound. Measured on the test machine 2026-12-08: forest_dark -32.0, mountain -32.1, forest -32.1, field_day -32.2, cave -32.0 LUFS (before: mountain -10.8, forest_dark -16.3, forest -46.3).
The user's complaint came from the sound gallery made 2026-12-06 14:35, before the levelling (18:48): it played the unlevelled files. A page with the shipped beds as they are now: https://claude.ai/artifact/LnLXxGXogD4Zoy62p16r2J.
Left as designed, not compensation: bed.ruin -2 dB and bed.tomb -6 dB are quieter variants on purpose (ruin shares wind_bare with wasteland and forest_dead; a tomb is near silence).
Not this ticket: forest_dark sounding busy ("packed with strange noise") at the same loudness is the choice of its source, a wind recording; FEAT.553 (a quiet bed plus occasional single sounds) is the fix.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: see Acceptance
Blockers / unverified: none

## Answer 2026-12-08

The question: Do forest-dark and mountain now sit right against the other beds (listen on https://claude.ai/artifact/LnLXxGXogD4Zoy62p16r2J or in the game)?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> They sounds read nice now

## Closed 2026-12-11 (Track C triage)

The user answered 2026-12-08 on the acceptance page: "They sounds read nice now" (tools/accept.py 2026-12-08-2309.json). Accepted; closed on that answer.
