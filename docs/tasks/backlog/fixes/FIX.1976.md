---
id: "FIX.1976"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Live session bugs"
verification: {"test": "input_layer_smoke passes: no play key acts on the login screen, the same keys act once a character is in"}
topic_plan: "self"
fast_check: "input_layer_smoke"
deep_check: "the user presses I on the login screen"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
stage: "in-progress"
branch: "fix/login-keys-1227"
worktree: "login-keys-1227"
assignment: {"session": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "name": "Live session bugs", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "login-keys-1227", "branch": "fix/login-keys-1227", "started": "2026-12-27T02:43:34Z"}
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
