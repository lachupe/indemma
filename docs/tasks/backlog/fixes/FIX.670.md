---
id: "FIX.670"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.670 — Course-gate door and described secret doors read the previous bake's table: a side may get a door on one bake and not the next
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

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

## Problem (filed by the arch coordinator, 2026-11-27, from the R2a hand-back)

R2a (FIX.569, ADR 0145, eae3349a9) added `EdgeWays.described_on()` and `EdgeWays.in_course()`, which read the LAST baked edge table
to avoid recursion while an edge is made. The edge bake loads that same table, so whether a course gate's side opens to the model across,
or a described secret door is built, can depend on the previous bake: the result is not a pure function of the inputs. The user calls
this a bug (2026-11-27). Fix: compute `described` and the course membership from the inputs (door_reads.json, side_kinds, courses)
inside the bake, in one pass, never from the previous output; a test bakes twice from scratch and compares.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: EdgeWays.described_on/in_course no longer exist in bake/src/tests (edges port); no test found
