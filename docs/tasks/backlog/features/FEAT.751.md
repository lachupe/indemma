---
id: "FEAT.751"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"visual": "Caras Galadhon gate stands on the middle of its road, white bridge 21954 is drawn, platforms look out over the forest"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "89 Python tests round the change; mallorn_city_smoke.gd"
deep_check: "Trial pictures of halls, pavilion, forge and platforms 22022, 22009, 22041; bake and landing gate"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/lorien-city-1224"
worktree: "mume3d-lorien"
stage_note: "Assigned to House kit on the user's word (2026-12-24); in work"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-lorien", "branch": "feat/lorien-city-1224", "started": "2026-12-24T21:54:47Z"}
---

# FEAT.751 — Caras Galadhon in Lorien on the house kit: walls, gate, tree houses and halls
## Goal and scope

Request: The user, 2026-12-24, to House kit: "Start 2 parallel sessions on lorien city and vale city (near beorn) / Oh and one more session on the dol guldurs settlement!" Later points: see the notes; the coordinator (2026-12-24, board) added the gate and the bridge 21954.
Outcome: Caras Galadhon (rooms 21955 to 22047, 22522 to 22525, 119481) is built on the house kit: turf wall with fosse, gate, great mallorns, flets, halls; the city stands in the middle of the four A Deep Fosse rooms (21829, 21830, 21823, 21824), no other room moves.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The city's gate stands on the middle of the road that leads to it (the old model's gate stands about 8 m east of it).
- The white bridge 21954 before the gate is drawn (white stone deck, solid below), not the grey corner slab.
- From the platforms, wall walks and towers (22529, 22026, 22041) one sees the golden forest to the horizon, with the wall and fosse below and the Celebrant in the south; no leaf ring at eye level.
- The city and its tree houses, halls (Hall, Library, pavilion, forge) are drawn in the house kit's materials and no archway stands anywhere.

## Validation

Python: the 89 tests round the change at the tip, then the full run (test_plant_levels fixed at the tip); Godot smokes scripts_compile_smoke and mallorn_city_smoke.gd; trial pictures of the halls, pavilion and forge; gate before hand-over. Details: storage/topics/feat-633/review-43/claude-1221/lorien-1224.md.

Capture rooms: 21954, 22022, 22009, 22041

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

## Request, 2026-12-24

The user, 2026-12-24, to House kit: "Start 2 parallel sessions on lorien city and vale city (near beorn) / Oh and one more session on the dol guldurs settlement!" Place: Caras Galadhon, rooms 21955 to 22047, 22522 to 22525, 119481. Branch feat/lorien-city-1224.

## The user on the platforms, 24 December 2026

On the pictures of the tree platforms: "This lorien platforn does not provide any view into the valleys." Platforms, wall walks and towers look out: no leaf ring at eye level, the golden forest to the horizon, the wall and fosse below, the Celebrant in the south (22529, 22026, 22041).

## The look and the city's place outside, 24 December 2026

The user on the sample pictures: "I think it fits well. We have an issue with lorien that there is like no place for the city cell and miniature." The look is approved. House kit's proposal, not yet decided: the city stands in the middle of the two by two block of the four rooms A Deep Fosse (21829, 21830, 21823, 21824), which become narrow strips round it.

## The city's place outside: decided, 24 December 2026

The user, asked whether the city should stand in the middle of the four rooms A Deep Fosse (21829, 21830, 21823, 21824) with these as narrow strips round it: "Go for it". The way in stays north of 21821 over the white bridge, 22495 gets narrower, no other room moves.

## Place on the map 2026-12-24

MAPEDIT.1526 (40dcaf480e on feat/lorien-city-1224): the city stands in the middle of its fosse, 24 x 20 m, the four Deep Fosse rooms as strips round it. Needs a found refresh and a bake.
