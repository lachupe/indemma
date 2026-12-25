---
id: "FEAT.395"
kind: "feature"
status: "done"
priority: "P2"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
landed: "1be7ce1df728 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.395 — Heard group calls shown by a shipped action, not GroupCalls' own code
## Goal and scope

Follow-up from FEAT.368 (landed 13e03a462, ADR 0156). Heard group calls ("flee", "rescue me" and so on)
still reach the banner through GroupCalls' own code (src/runtime/hud/group_calls.gd), not through a
shipped `#action ... #show banner`. Make them a shipped action the player can read, switch off or copy.

The blocker: a powwow pattern cannot check "the speaker is in my group" or "the line is only call words".
So actions need a condition the pattern alone cannot give, for example a `$group` test or a matcher
hook, or GroupCalls stays and the ticket closes with that reason.

## Acceptance

- Heard group calls show in the banner as today, from a shipped action that only shows, never sends (ADR 0156).
- A call from someone outside the group, or a line with other words, does not show.
- `#action` lists the shipped call action with its label, and the player can switch it off.

## Validation

group_calls smokes plus client_actions_smoke, then quick_gate. No bake.

## Decisions and evidence

- The FEAT.368 worker left this because converting would lose the group and call-word checks.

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

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
