---
id: "FIX.2359"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "connected_profile_smoke over a change of character in every packet order"}
topic_plan: "self"
fast_check: "connected_profile_smoke"
deep_check: "landing gate"
track: "Bugfixing"
---

# FIX.2359 — A change of character can count the first room for the character that left, or not at all
## Goal and scope

Request: found by independent review 173 of FIX.2320 (30 Dec), by reading; nobody has seen it in play.
Cause: CharVitals.clear() keeps the old `character` when a character leaves. If the next one's Room.Info and position come before Char.Name, note_visit() still takes it for the old one.
Outcome: the first room is counted for the character who stands in it, in every order of the packets.

## Acceptance

- A leaves, B's Room.Info and position come before Char.Name: the room is not counted for A's profile.
- The same order with B's profile already chosen on the account screen: B's first room is learned without a typed look.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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
