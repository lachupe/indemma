---
id: "FIX.2208"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the roof of the Mayor's Office meets its walls"}
topic_plan: "self"
fast_check: "lid_height_map_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2208-house-lid-1228"
worktree: "mume3d-bf-2208"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2208", "branch": "fix/2208-house-lid-1228", "started": "2026-12-28T18:33:25Z"}
track: "House kit track"
---

# FIX.2208 — The Mayor's Office 2217: the roof stands 1.44 above its walls
## Goal and scope

lid_height_map_smoke. 2217 is squeezed to half a cell (MAPEDIT.289, 290) and wears the named model great-house.json; lid_placement.gd keeps a named model at full scale while the walls shrink. Whether a player sees the gap is not known: look first. No bake expected.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- A picture shows what is seen today, before any change.
- The roof meets the walls of 2217, 110143 and 2219, by a rule for named models in squeezed rooms.
- lid_height_map_smoke and great_house_group_smoke are green. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

lid_height_map_smoke, great_house_group_smoke; pictures of the house.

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

28 Dec: looked at from four sides and from inside (2208-sheet.png): no gap; the great house stands on its own walls and the smoke measures a general eave height instead (2208-findings.md). Proposal to the user: measure a named house by its own walls and eaves. Seen beside it: torn stone trim inside 2217 and 110143, see FIX.1469.
