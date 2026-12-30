---
id: "FIX.2248"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
track: "House kit track"
verification: {"scenario": "Castle wall 5046 and Fornost 17860 have solid support with clear stairs, open views and no stacked duplicate walls."}
topic_plan: "self"
fast_check: "tests/test_tower_bodies.py"
deep_check: "Inspect both tower stacks, floor contact and access in the installed bake, and order the remaining indoor layout census"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "in-progress"
branch: "fix/rv-tower-coverage-29"
worktree: "mume3d-rv-tower-coverage-29"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-tower-coverage-29", "branch": "fix/rv-tower-coverage-29", "started": "2026-12-29T18:49:24Z"}
---

# FIX.2248 — Indoor places still on the old automatic layout, and towers drawn as hanging floors: census, order, then place by hand
## Goal and scope

The user reports hanging tower floors at 5046 and 17860, plus old automatic indoor layouts. Check the existing tower bodies against the room text and the installed bake. Preserve the open views, entrances, stairs and roofs described in each room. Keep the broader layout census separate from these two reports.

## Acceptance

- Room 5046 and its upper tower 5045 have continuous visible support down to the castle yard. The player can see north and reach both stairs.
- Fornost 17860 has an open battlement with walls and supports under it through 17859 and 17858. The stair and banner remain visible where described.
- List remaining indoor layout candidates by priority and keep the ticket open while required layout work remains.

## Validation

Use tests/test_tower_bodies.py and tower_bodies_smoke.gd. Verify both original cameras on the fresh bake and inspect walls and entrances from below.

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

## Request and evidence

Request: the user, 2026-12-29: "towers, old layout ... unfinished readings ... Old layout still being in use"; reports that night at 5046 ("just some hanging floors, there is no building around") and 17860. Measured counts, cause and split: storage/topics/old-kits-1229/PLAN.md (census.py, visible.py, OLD-KITS.tsv).

## Note 2026-12-29

I take the duplicate tower boxes reported by Arch alongside 5046 and 17860. Check 17858/17860, 1494/114537, 11454/11466, 117448/117452, 11491/11586. Preserve each floor's exposed architecture and openings while eliminating duplicate geometry.

## Note 2026-12-29

29 Dec, wide1229b source. 5046 has 13 wall pieces and 17860 has 12, both down to -1.5 m. storage/topics/rv-outdoor-28/tower-check.py confirms coincident boxes in all five pairs, plus 5046/5045 and 17859/17860. This proves repeated geometry in source, not simultaneous display. Check both separate and combined views on the installed bake before suppressing any body. Tower tests 49 passed, 5 skipped.

## Note 2026-12-31

31 Dec, from above on world-dbe85e8a: 5046 and 17860 stand on walls down to the ground, with battlements and the stair openings; no hanging floors in these views. Views from below and the layout census remain.
