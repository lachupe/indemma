---
id: "FEAT.445"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.445 — Study: do bake and render support outdoor rooms on storeys
## Goal and scope

Study: do the bake and the renderer support an outdoor up/down room on a storey above or below another (ADR 0203)? Find what breaks (the storey window hides other storeys, ADR 0018) and what would be needed. Result as a finding, no code change.

## Acceptance

- A recorded answer: supported, partly (what fails), or not, with a minimal example room pair checked off-screen where captures are allowed.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

The user, 2026-12-01: "yes, not sure if this is supported technically". ADR 0203 allows it for truly stacked rooms; hand specs do not rely on it until this answers.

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

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
