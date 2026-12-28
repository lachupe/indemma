---
id: "FIX.2113"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The ivy stands on the white structure on the baked map"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
---

# FIX.2113 — Rivendell pavilion ivy does not mount on the white structure after the nb3 bake (test_rivendell_interiors, red on main)
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: the ivy of Rivendell's pavilion stands on the white structure on the baked map.

## Acceptance

- test_rivendell_interiors is green on the baked map.

## Validation

Checks: tests.test_rivendell_interiors.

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
