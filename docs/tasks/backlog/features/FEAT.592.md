---
id: "FEAT.592"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "dd82ddcaa02a 2026-12-13"
asked_user: "2026-12-16 dd82ddcaa02a 83fcef9134dad641 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.592 — Fight panel: simplify it
## Goal and scope

The user, 2026-12-10, from their install 86c4c606 (request c82616ed6ea0681897e4f9823eadb61b, Cockfighting Grounds 3930), verbatim:
"simplifz fight panel"

The fight panel should be simpler. No picture. What to drop or merge is a design call (Fable decides when the user is away, recorded as Fable's).

Fact and owner: not looked up (the fight panel; `tools/facts.py who fight`)

## Acceptance

- The fight panel shows fewer, clearer parts; the user accepts the look.

## Validation

quick_gate; the fight panel's smoke; a picture for the user's look.

## Decisions and evidence

- 2026-12-11, Bug Fixes session: filed from the user's request (intake).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
