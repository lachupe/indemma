---
id: "FIX.1593"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-d5"
verification: {"test": "test_audio_no_game_text.py and fight_sounds_smoke pass"}
topic_plan: "self"
fast_check: "tests/test_audio_no_game_text.py"
deep_check: "fight_sounds_smoke"
stage: "baking"
branch: "fix/audio-game-text-1223@900254082d"
worktree: "mume3d-sound"
stage_note: "package bake1223"
assignment: {"session": "fdac586b-80ce-54e8-b504-721b8751231e", "name": "mume-d5", "machine": "archalpha", "worktree": "mume3d-sound", "branch": "fix/audio-game-text-1223@900254082d", "started": "2026-12-23T19:40:05Z"}
implementers: ["fdac586b-80ce-54e8-b504-721b8751231e", "mume-d5"]
review: {"reviewer": "independent reviewer", "day": "2026-12-23", "sha": "900254082d5d", "verdict": "land", "check": ["test_audio_no_game_text.py", "fight_sounds_smoke"], "source": "reviewer's hand-back to session mume-d5, 2026-12-23", "topic": {}, "recorded_by": "fdac586b-80ce-54e8-b504-721b8751231e"}
---

# FIX.1593 — Creature idle cries hold MUME's position words in the audio code: test_audio_no_game_text is red on main
## Goal and scope

The audio code holds no game text (ADR 0272). fight_sounds.gd listed MUME's position words itself, so test_audio_no_game_text is red on main since 2026-12-23.

## Acceptance

- test_audio_no_game_text is green on main.
- A sleeping, stunned, incapacitated, dying or dead creature still gives no idle cry; every other creature still can.

## Validation

- test_audio_no_game_text.py passes.
- fight_sounds_smoke (idle_checks) passes: every sleeping, stunned, dying or dead word is silent.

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

## Cause and fix

Landed with 2a4e1e1af6: fight_sounds.gd listed the words itself. It now asks AvatarState.of_word, the owner of those words. The landing gate did not pick test_audio_no_game_text for a change under src/runtime/audio, so the fault went through: the picker finds Python tests by the files they name, and this one reads a folder.

## Independent review 2026-12-23 · 900254082d5d · independent reviewer

- reviewer: independent reviewer
- day: 2026-12-23
- sha: 900254082d5d
- verdict: land
- check: test_audio_no_game_text.py, fight_sounds_smoke
- source: reviewer's hand-back to session mume-d5, 2026-12-23
- recorded_by: fdac586b-80ce-54e8-b504-721b8751231e
