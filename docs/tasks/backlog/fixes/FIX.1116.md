---
id: "FIX.1116"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "60d2868e3448 2026-12-12"
asked_user: "2026-12-16 60d2868e3448 476a38b555ce51a7 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1116 — Footsteps not heard on the Road to the Grey Havens (1871) with the footstep sounds switched on
## Goal and scope

Footsteps (and hoof beats) sound from the first moment a figure moves and stop when it stops, on every move, the
shortest included. Owned: src/runtime/audio/step_sounds.gd (contacts()), tests/step_sounds_smoke.gd. FEAT.550 built them.

Fact and owner: none (sound timing; no registered fact).

## Acceptance

- The user, 2026-12-12: "footsteps noise should happen directly when you start moving and end when you stop, same about horses etc".
- A move of one room sounds at least one step; a longer walk sounds one per foot contact; nothing after the figure stops.

## Validation

step_sounds_smoke (a one-room leg's real stride sequence sounds once; a starting walk lands its first foot); quick_gate.

## Decisions and evidence

Probe on the shipped map (headless, the explorer offline), the user's room 1871 walked east to 1872 and 1873:
- the sound path works: StepSounds.step_shot(FOOT, ROAD) gives step.foot.gravel and ShotVoices.play() plays it;
- each move restarts the gait clip at phase 0 (the body stands idle between moves) and lasts under half a cycle:
  strides 0.00 -> 0.26 and 0.00 -> 0.33;
- StepSounds.contacts() counted a footfall only when the phase passed 0.5 or 1.0 and none as a walk started ("a walk
  that starts has made no step yet"), so no move of one room ever sounded a step: only a walk longer than half a
  stride could, and play moves room by room.
Cause: the start of the clip is a foot contact (phase 0), and it was not counted. Fix: a walk that starts lands its
first foot (contacts(-1, now) = 1 + the contacts up to now), for feet (2 beats) and hooves (4) alike. When the figure
stops its stride is -1 and no step follows; a step already sounding is one footfall of 0.2-0.5 s and ends by itself.

## Handoff / resume

Updated: 2026-12-12 CET
Commit: fix/footsteps-1116
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: StepSounds.contacts() counts the contact a walk starts on.
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: land; the user hears it in the next build.
Blockers / unverified: heard only by the user in play; the probe proved the contacts and the sound path headless.

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| 061f472cdccc511f968a86ad178d8c19 | 1871 Road to the Grey Havens | "cant hear footsteps" | `<keep>/finds/request-pictures/061f472cdccc511f968a86ad178d8c19.webp` |

Arrived 2026-12-12T10:41:25Z, install 10947ad3, client 0.2.0. The user, 2026-12-12: the complaint came with a screenshot of the settings showing the footstep sounds configured on. Footsteps are FEAT.550's (action sounds: footsteps by ground).
