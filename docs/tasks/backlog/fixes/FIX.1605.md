---
id: "FIX.1605"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"scenario": "A shell room beside a built room 4.6 m higher climbs to its floor and the built side lies level"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Cave shell bake and pictures"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:55Z"}
track: "House kit track"
---

# FIX.1605 — Twelve falling sides of 4.5 or more in built rooms need the cave shell cut again (after flat floors, FIX.1585)
## Goal and scope

Request: Analysed 2026-12-24 (storage/topics/feat-633/review-43/claude-1221/fix-1585-1589.md lists the 12 sides).
Outcome: Twelve falling sides of 4.5 m or more between a cave-shell room and a higher built room are cut again: the shell's lower room carries the rise to the built floor along the way out, and the built side lies level. Proposal, not implemented; open point: step 7k does not know floor.built.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A shell room beside a built room 4.6 m higher has its floor climbing to the built floor at the shared side, with headroom over it.
- The built side lies level (side_height returns 0 there).

## Validation

Unrun: tests, Godot, bake, gate, pictures; names not decided. Rooms: the 12 sides are in fix-1585-1589.md; not named in the ticket.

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

## State 2026-12-24: analysed, no code changed (branch fix/1605-falling-sides-1224 = origin/main 95d38da78b)

Source: storage/topics/feat-633/review-43/claude-1221/fix-1585-1589.md (the 12 sides). Cause: a cave-shell room is level up to the side where its way crosses into a built room (bake/cave_shell/mesh.py floor_field, 'openings'), and grades() ramps only links between two shell rooms. The higher built room therefore drops to the shell floor in its last unit (bake/layout_py/map_elevation.py side_height, holds_level). Proposed change, not implemented or verified: (1) in the shell, the lower room carries the rise to the built floor along the way out, by the graded()/ramped() mechanism so the roof keeps its height; (2) side_height returns 0 for that built side; (3) known ways only, a hidden way would show a ramp to a blank wall. Open point that outgrew a small ticket: step 7k does not know floor.built (bake/layout_py/built_floor.py needs the layout rule view). It needs that fact as a declared input of 7k (e.g. recorded in the found layer like facts.chamber), or a decision that the shell ramps up to every higher room it does not draw, which also changes natural rooms. Before pickup: route refuses until ## Acceptance and ## Validation are filled. Suggested acceptance: a shell room beside a built room 4.6 higher has its floor climbing to the built floor at the shared side with headroom over it; the built side lies level. Unrun: everything (tests, Godot, bake, gate, screenshots).
