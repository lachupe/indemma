---
id: "FIX.645"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.645 — Cave entered up out of a river: cut its mouth seat into the bank's cliff face (12721)
## Goal and scope

Follow-up of FIX.636 (Fable's placement, point 2). A cave entered by a way up out of a river now draws CaveMouth's rock on the bank
side (BankMouth, s1125g), but at 12721 River Glanduin, whose words name "a black patch half way up the cliff side", the rock stands at
the cliff's foot, partly in the water: the land stage lays no mouth pocket for a vertical way. Lay a mouth seat in the bank's cliff
face at the bake's side and sill (mouth_seats.json `banks`, instance_rules.bank_of()), so the mouth is cut into the rock as a sideways
cave mouth is (ADR 0043), by rule for every such way.

## Acceptance

- At 12721 the mouth is set into the east cliff face at its sill, nothing past the bank line into the water; 4745 unchanged or better.
- By rule (bank rows of the bake), no per-room line.

## Validation

Capture 12721 and 4745 play and eyes after the landing bake; the mouth-seat tests the sideways seats have.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
