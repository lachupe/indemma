---
id: "FIX.2154"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Every known way up of a shell room has its steps inside the shell and an opening above; 13415 in pictures"}
topic_plan: "self"
fast_check: "a smoke that counts the ways up of shell rooms"
deep_check: "pictures of 13415 found and unfound"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/bugfixing-joint-1228a"
worktree: "mume3d-bf-2017"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2017", "branch": "fix/bugfixing-joint-1228a", "started": "2026-12-28T08:41:12Z"}
---

# FIX.2154 — Cave 13415: once the way up is found its steps stand outside the rock and the cave ceiling stays closed over it
## Goal and scope

Request: found while proving FIX.2148, 2026-12-28.
Outcome: a found way up in a cave room drawn by the cave shell is seen from inside: its steps or ladder stand in the room and lead into a dark
opening in the ceiling.
Constraints: ADR 0504 (nothing shows before the find); the user, 2026-11-30: ways up in caves get a dark opening in the ceiling rock.

## Acceptance

- 13415, found: steps inside the shell, a dark opening above them. Not found: nothing (FIX.2148).
- All found and open ways up in shell rooms are counted: steps outside the shell 0, ceiling closed over the way 0.

## Validation

A smoke over the count; pictures of 13415 from the eyes toward the way, found and unfound.

## Decisions and evidence

- 2026-12-28: storage/topics/bugfixing-1224b/2148-sheet.png, rows 3 and 4: the blocks stand past the shell's edge. Not FIX.2022, which is about
  a wall opening cut too early.
- To check first: is it so for ways that were never hidden, and since when.

## Handoff / resume

Next action: count, then name the cause.
Blockers / unverified: whether it is older than FIX.2148

## Decisions and evidence

28 Dec, the user: "Concentrate on bugfixes, which require no bake. Until the next bake is planned that is". This one needs a bake: it waits for the next planned one.
