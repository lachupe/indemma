---
id: "FIX.1064"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1064 — Examining a mob from the dialog options writes its full equipment output into the log transcript
## Goal and scope

The user, 2026-12-10, from their install 86c4c606 (request 047028afde1d672d218c1004753d927b, The Crown of Arnor Inn 3926), verbatim:
"Why is full equipment output for two mobs i examined using dialog options in the log trasnscript?"

Examining a mob through the client's dialog options sends a command whose whole answer (the equipment listing) lands in the log transcript, where the player did not type it. Decide where a dialog's own command output belongs (the dialog that asked, not the transcript), one rule for every dialog command. No picture.

Fact and owner: not looked up (the transcript; `tools/facts.py who transcript`)

## Acceptance

- An examine from a dialog option shows its answer where it was asked, not as full output in the log transcript.
- A rule test sends each dialog command kind and checks the transcript.

## Validation

quick_gate; the related smoke.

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
