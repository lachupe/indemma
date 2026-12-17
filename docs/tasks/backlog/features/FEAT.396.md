---
id: "FEAT.396"
kind: "feature"
status: "open"
priority: "P3"
area: "gameplay/hud"
renamed_from: []
owner: "unassigned"
---

# FEAT.396 — #show bubble zone: a line over the speaker's head
## Goal and scope

Follow-up from FEAT.368 (landed 13e03a462, ADR 0156). `#show` has the zones log, comms, combat, group,
info, notice, banner and status. The planned `bubble` zone, a line shown over the speaking figure's head
in the 3D view, is not built.

## Acceptance

- `#show bubble TEXT` inside an action whose line names a speaker shows TEXT over that figure for a few
  seconds. With no known speaker it falls back to `notice`.
- Bubbles never cover the player frame and fade on their own. Several speakers stack without overlap.

## Validation

A smoke for the speaker lookup and fallback, a capture of one bubble, then quick_gate. No bake.

## Decisions and evidence

- Not built in FEAT.368, which shipped the other zones.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
