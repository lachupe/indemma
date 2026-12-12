---
id: "FIX.1109"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1109 — pandora_match --all fails C2 for creaking-stream (15748687 e -> 953 reaches 1 room of 7); committed pandora_match.json hid it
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

## Found 2026-12-12 (Bake split session)

`python3 -m bake.inputs.pandora_match --all` exits 1 on main: area creaking-stream (not draft), check C2 "the traversal does not reach this room" (from mume:15748687 e -> mume:953, A Landing into An Old Mountain Hut); the traversal reaches 1 room where the area note describes 7. The committed data/world/pandora_match.json holds the same failed C2: written by hand, exit code ignored. In the step-folder bake it is step 1m, which stops on it; fix the map, the area anchors or the traversal before the step-folders landing. No loosening, no draft flag.
