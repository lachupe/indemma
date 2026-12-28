---
id: "FIX.2151"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2151 — Four walls are still read up or down wrongly by the word rule: 101673 north, 5521 west, 14150 west, 117822 north
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: 101673 north, 5521 west, 14150 west and 117822 north read up or down as their room's words say.

## Acceptance

- The four walls read as their words say, and no other side of the map is made worse; every side that changes is listed with its words.

## Validation

Checks: the word rule's Python test (new cases).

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
