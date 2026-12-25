---
id: "FIX.1098"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a DeepSeek and a Sonnet worker led by the Bugfixing session", "mume-9f"]
landed: "7b5b5bfcce8b 2026-12-24"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "066daced9bf8", "verdict": "land", "check": ["test_stale_imports.py"], "remaining": "Temple_Column_3's old import (.scn, .md5) must be deleted and imported again in the main checkout and 50 worktrees; then stale_imports.py --scenes exits 0 and a Godot run shows no UID warning", "source": "<storage>/topics/bugfixing-1223/review-tools3.md; review started by the Bugfixing session, which led the builders", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "7b5b5bfcce8b 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Independent review 2026-12-23 · 066daced9bf8 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 066daced9bf8
- verdict: land
- check: test_stale_imports.py
- remaining: Temple_Column_3's old import (.scn, .md5) must be deleted and imported again in the main checkout and 50 worktrees; then stale_imports.py --scenes exits 0 and a Godot run shows no UID warning
- source: <storage>/topics/bugfixing-1223/review-tools3.md; review started by the Bugfixing session, which led the builders
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
