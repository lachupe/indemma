---
id: "FIX.1098"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
stage: "in-progress"
branch: "fix/1143-1098-1482-tools-1223"
worktree: "mume3d-bf-tools2"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-tools2", "branch": "fix/1143-1098-1482-tools-1223", "started": "2026-12-23T16:34:30Z"}
---

# FIX.1098 — Temple column texture variants carry a stale image UID (Temple_Column_3 low variant)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: tests/test_texture_imports.py asserts that every texture variant carries a valid image UID (Temple_Column_3 low variant included).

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

## Seen 2026-12-12 (the user, playing main ca67ec5aba)

    WARNING: res://assets/texture_variants/meshy/low/props/meshy-forgotten-temple/Temple_Column_3.glb: In external resource #1, invalid UID: uid://bfep1ocoayyvh - using text path instead: .../Temple_Column_3_Image_2.jpg

The low texture variant keeps a UID its image no longer has: the variant maker must write the image UID of the file it points at.
