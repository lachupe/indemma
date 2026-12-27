---
id: "FEAT.772"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"visual": "Both Rivendell ledge stairs 104122 to 104152 and 104156 to 111185 have solid stone sides"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Godot smoke on the two ways (name not decided)"
deep_check: "Bake step and look at the four rooms"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "fix/rivendell-stairs-1227"
worktree: "mume3d-rivendell-stairs-1227"
stage_note: "Inspect both ledge stairs and implement the missing sides."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-rivendell-stairs-1227", "branch": "fix/rivendell-stairs-1227", "started": "2026-12-27T10:34:28Z"}
---

# FEAT.772 — Rivendell: the two ledge stairs with solid stone sides
## Goal and scope

Request: The user (2026-12-23/24): 'such stairs should take the space at least. there should be no openings left and right'; 'Never put a single archway anywhere. Never'; on the ledge below the house: 'Well, build it'.
Outcome: Rivendell's two ledge stairs (104122 down to 104152, 5.1 m; 104156 down to 111185, 2.7 m) get a solid stone side on each side, as wide as the stair room's remaining width. Proposal in the notes (a cheeks option in Mesher.flight for the rivendell_house wall kit), not decided.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- On the stairs 104122 to 104152 and 104156 to 111185 a solid wall of the kit's stone stands on each side from foot to head, to the top step plus the balustrade; there is no opening left or right.
- No frame or archway stands free at the foot or head; the stair's own end walls close it.

## Validation

A Godot smoke on the two ways (name not decided) and a bake step to look at; the look needs a review. Starts after feat/town-hillside-1224 (FEAT.763) lands.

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

## Request and proposal, 2026-12-24

Rule of the user (2026-12-23/24): 'such stairs should take the space at least. there should be no openings left and right'; 'Never put a single archway anywhere. Never'; on the ledge below the house: 'Well, build it'. Findings of the hillside worker: The two ways (104122 down to 104152, 5.1 m; 104156 down to 111185, 2.7 m) are drawn by RoomWaysBuilder as a plain stone flight of width size.x-0.2 with nothing at its sides (Mesher.flight; a wooden one gets two beams). Cheeks exist only in KitStair, which needs a finished room and a wall kit of data/house_kit/dwarven_stairs.json (`kits`: the dwarven ones, dwarven step/cheek/newel parts, low cheeks, up-flights only); floor.bed_stair is for ramps between rooms of one storey and does not apply. So Rivendell has no solid-sided stair. Proposal for a piece: in Mesher.flight, a `cheeks` option for the stone flight of a room whose wall kit is Rivendell's (rivendell_house): a solid wall of the kit's stone on each side, from the flight's foot to the head, as wide as the stair room's remaining width (the stair "takes the space"), to the height of the flight's top step plus the balustrade, and closed at the foot and head by the stair's own end walls so that no frame stands free; plus a rule row in the stair table, a Godot smoke on the two ways, and a bake step to look at. Needs a Godot run and review of the look; not done. After feat/town-hillside-1224 (FEAT.763) lands. Not started.

## Rooms to look at

Capture rooms: 104122, 104152, 104156, 111185

## Dependency taken from this record's own text, whole ticket (2026-12-25)

Depends on: FEAT.763
