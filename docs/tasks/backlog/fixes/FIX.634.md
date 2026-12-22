---
id: "FIX.634"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.634 — Gnawed bones prop renders as flat black lumps
## Goal and scope

In cave 96163 the 'gnawed bones' prop renders as flat black lumps (props material, not the shell; seen by the Cave session 2026-11-24). Fix the prop's material or model.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25: the bones rule's `heap` and `pile` looks (data/props/rules.json, "a pile of gnawed bones" in 96163) drew
Single_Bones_Heap, a heap of dark grey rubble shards with a few slivers of bone at both texture levels: black lumps in cave light.
The other eleven bone pieces are pale bone. Both looks now draw dungeon_skeleton_heap (ribs, long bones, two skulls), 1.2 wide.
Single_Bones_Heap stays installed, unused.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-a
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: heap/pile -> dungeon_skeleton_heap
Validation: Blender renders of all 12 bone pieces; a capture of 96163 after landing
Next action: capture 96163 after the landing
Blockers / unverified: <explicit, or none>

## Track C triage 2026-12-11

data/props/rules.json bones heap now dungeon_skeleton_heap; the capture is owed.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: data/props/rules.json:3043 bones heap now dungeon_skeleton_heap (FIX.634 comment); capture owed.
