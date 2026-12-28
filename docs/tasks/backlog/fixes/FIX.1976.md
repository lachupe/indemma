---
id: "FIX.1976"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "input_layer_smoke passes: no play key acts on the login screen, the same keys act once a character is in"}
topic_plan: "self"
fast_check: "input_layer_smoke"
deep_check: "the user presses I on the login screen"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
landed: "86eef316057f 2026-12-27"
landed_work: "86eef316057f"
review: {"reviewer": "Independent reviewer (step work and login keys)", "model": "opus", "day": "2026-12-27", "sha": "9a546e694b", "verdict": "land", "check": ["input_layer_smoke"], "remaining": "The user presses I on the login screen", "source": "subagent reports to Live session bugs, 2026-12-27: HOLD at 644f3f2228 and at b06f033647; the reviewer said the hold is met by blocking an empty command before play, with a release: check and a green gate, which 9a546e694b has", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "landed": "86eef316057f 2026-12-27"}
track: "Bugfixing"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1976 — Play keys act on the login screen: I opens the inventory while no text field has the caret
## Goal and scope

Request: the user, 2026-12-27, laptop: "Mmmm, login screen, typing char name, somehow opened inventory. Yep, while not in text input field, i can press I and open inventory dialog".
Outcome: before a character is in, keys and mouse buttons bound for play do nothing. Sound, Developer and Project commands still answer; Text commands answer where the login runs in the terminal. Not in scope: the keys inside dialogs and text fields.
Constraints: every key stays a binding to a command; the offline playground (no login) keeps all its keys.

## Acceptance

- On the login screen with no text field active, I does not open the inventory, and no play key or mouse binding sends a command.
- Once a character is in, the same keys act as before.

## Validation

input_layer_smoke (login_keeps_play_keys_away). key_presses_smoke fails the same eight held-Y checks on main 7f21d64c93, so they are not from this change. Live: the user presses I on the login screen.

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

## Note 2026-12-27

fix/login-keys-1227 @ f5aec16267: the new check in input_layer_smoke passes. key_presses_smoke fails 8 checks about a held Y (window, text field, dialog, link down) and fails the same 8 on unchanged main 7f21d64c93, so they are not from this fix. Likely cause, not proven: the shipped keys now bind Y to #prompt (data/config/system/keys.txt).

## Independent review 2026-12-27 · 9a546e694b · Independent reviewer (step work and login keys)

- reviewer: Independent reviewer (step work and login keys)
- model: opus
- day: 2026-12-27
- sha: 9a546e694b
- verdict: land
- check: input_layer_smoke
- remaining: The user presses I on the login screen
- source: subagent reports to Live session bugs, 2026-12-27: HOLD at 644f3f2228 and at b06f033647; the reviewer said the hold is met by blocking an empty command before play, with a release: check and a green gate, which 9a546e694b has
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
