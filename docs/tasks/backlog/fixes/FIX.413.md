---
id: "FIX.413"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.413 — A doorway prop's material ignores its words: 563's carved wooden arch stands as dark stone
## Goal and scope

A doorway prop (the props layer, FEAT.126: an archway standing as a way's prop) takes its look from the prop kind alone, never
from the words that name it. 563 Grazing Fields, way south: "Tall birches stand as pale sentinels on both sides of a carved,
wooden arch which marks the beginning of a trail" stands as a dark stone arch on the grass (pictures:
storage/feat144-gallery/{before,after}/arch-wood.png, the same before and after FEAT.144 T10).

The class: a way prop's material (stone, wood, ruin, the place's kit) should come from its words, as FEAT.144 T10's arch piece
does (RoomFacts.arch_reading(): "wood", "ruin"; RoomArches.choice()). Better still, the prop and T10's arch become one thing:
FEAT.144 T2 ("way props are a side's look, never loose, never doubling a door") is that class, and this record is its first
case. About 45 ways carry an arch through a doorway prop today (FEAT.144 T10's probe).

## Acceptance

- A way prop's material follows its words (wood, stone, ruin) and else the place's own stone, by the same reading as T10.
- 563 south: a timber arch.
- A rule test on synthetic rooms; no room list.

## Validation

The props smokes and arches_smoke; a props bake (tools/props_bake.sh) if the layer's data changes; the plain quick gate.

## Decisions and evidence

Found 2026-11-08 by the openings session in the FEAT.144 gallery; filed at the coordinator's request.

## Handoff / resume

Landed on main fa88a14b1 (checked 2026-11-09 by git log --grep; records pass). A test guards it, so done.

Updated: 2026-11-08 (Europe/Berlin)
Commit: see FEAT.144 T2 commit on feat/144-t2-t3-t8
Implemented: way props are the side's arch (RoomArches), material from the words by RoomFacts.way_reading(); 563 south is the timber frame
Validation: tests/arches_smoke.gd and the smokes listed in the FEAT.144 T2 note; picture storage/feat144-t2-check/arch.png
Next action: none
Blockers / unverified: none
