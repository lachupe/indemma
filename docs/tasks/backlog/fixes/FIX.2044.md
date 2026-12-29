---
id: "FIX.2044"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2044-cutaway-back-faces-1227"
worktree: "mume3d-bf-2035"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2035", "branch": "fix/2044-cutaway-back-faces-1227", "started": "2026-12-27T11:13:16Z"}
track: "House kit track"
---

# FIX.2044 — Dark patches in a ruin that stays up around the player: back faces of its hollow walls and rubble under the cutaway (2227)
## Goal and scope

Request: found beside FIX.2035.
Outcome: the cutaway (MapRoof both_faces, palette_both.gdshader) opens the hollow walls and the rubble shell of a kept-up ruin and draws their back faces, which read dark. That they read dark because of the shell's own shadow is an inference. Source: storage/topics/bugfixing-1224b/2035-findings.md.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From inside 2227, 105510, 14409 and 113746 no dark patch stands on the walls or the rubble; seen in the game.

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

## Decisions and evidence

29 Dec, the user: "All the house kits and town tickets assign to house kit track." Handed from Bugfixing to the House kit track. Earlier work: branch fix/2044-cutaway-back-faces-1227; read the notes above before starting anew.
