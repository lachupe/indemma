---
id: "FEAT.572"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.572 — Ambient critters from the readings: birds, crows, bats, insects, fish that neither fight nor block
## Goal and scope

The user, 2026-12-08: "what is happening in the rooms, or may be happening because of the surroundings." Split from
FEAT.563 step 4b.

The group reading gr-1 names creatures in motion that are scenery, not mobs: 363 rooms carry a `creatures` effect row
(loop: 162 stated, 76 inferred; event: 71 stated, 64 inferred), and the instance profiles list creatures per place (the
Troll Caves: bats in some parts, insects and rats in others). By subject: birds 138 rooms, insects 108, crows and ravens
23, squirrels, rabbits and deer 19, bats 9, fish 4. Their sounds are already in the room sounds table.

What to build: small ambient animals that neither fight nor block nor can be targeted, placed from a table made like the
room sounds (one writer, catalogue ids only): birds circling or flushing from trees, crows on ruins, bats under cave
roofs, insect swarms over marsh and carrion, fish rising in pools. First as cheap flocks (a few animated quads or
particles per room, one draw call a kind); real models only for kinds the user picks after the look.

Depends on FEAT.571 (the room effects table and player): critters are one more catalogue family in the same table and
player, so this ticket starts after it.

Price, stated before anything is built: no reading cost. About one and a half worker-days on top of FEAT.571 for the
five flock kinds; real animated models are a separate model request each (skill indemma-request-model), priced when
asked.

## Acceptance

- Rooms whose words state birds, bats, insects, crows or fish show them; they cannot be attacked, targeted or bumped.
- A mob of the same kind in the room is still the game's mob: the ambient ones never stand in for it.
- The draw cost stays inside FEAT.571's budget and the same switch turns them off.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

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

## Dependency taken from this record's own text, whole ticket (2026-12-25)

Depends on: FEAT.571

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
