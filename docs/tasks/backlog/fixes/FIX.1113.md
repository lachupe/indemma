---
id: "FIX.1113"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1113 — Character setup page: name the profile import, keys layout and discovery choices so a player understands them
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

## The user's words (2026-12-12, character setup after v0.2.0)

"The profile selection right below should be called something like Aliases, Bindings
Selector "Import from: "Build in templates"
Keys layout "default" only, i dont know the other options
Discovery options below it are confusing."

## Wanted

1. The profile selector below the character: labelled for what it brings (aliases, bindings), as "Import from:" with the first choice "Built-in templates".
2. Keys layout: only "default" offered.
3. The discovery options: worded so a new player understands what each does (wording to the user before landing).
