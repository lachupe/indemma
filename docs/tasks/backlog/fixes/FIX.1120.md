---
id: "FIX.1120"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c834b757cf84 2026-12-13"
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization round 2, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T10:03:00Z"}
---

# FIX.1120 — A tree's canopy stretched flat and floating over Sandy Ground (1158): the flying platform
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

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

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| 05102f786e267069f47e6a8f43737688 | 1158 Sandy Ground | "This flighing platform has to go" | `<keep>/finds/request-pictures/05102f786e267069f47e6a8f43737688.webp` |

Arrived 2026-12-12T10:30:35Z, install 10947ad3, client 0.2.0. Picture: a tree whose canopy is stretched into a long flat slab, far wider than tall, held level in the air beside its trunk, a branch running through it.

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2210.json):

> The canopy is still where it was
