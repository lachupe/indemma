---
id: "FEAT.396"
kind: "feature"
status: "done"
priority: "P3"
area: "gameplay/hud"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
