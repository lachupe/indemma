---
id: "FEAT.214"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/caves"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.214 — Plain caves take variations or props from their neighbouring culture (188 cave rooms with no wall style)
## Goal and scope

188 cave rooms have no wall style of their own, and every cave neighbour they have shares one style: orcish 18, dwarven 33,
cut rock 109, the rest small groups. They keep plain cave walls, but take cave variations or props from that neighbouring
culture (e.g. orcish: crude timbering, bones, rough-hewn niches; dwarven: dressed stone patches, worked lintels at ways, braziers;
cut rock: tool-marked faces, squared openings), so a plain cave reads as part of the place around it.

Belongs with the FEAT.212 cave shell: build it on the shell (variations of the shell's faces, props placed on it), after the mains.

## Acceptance

- A plain cave room whose cave neighbours share one culture shows that culture's variations or props; its walls stay cave walls.
- The culture is read once per room from its neighbours (one rule, no per-room list); rooms with mixed or no styled neighbours are unchanged.
- A rule test on a synthetic cave group; no Meshy without the user's word.

## Validation

The cave smokes of FEAT.212; off-screen before/after of one room per culture.

## Decisions and evidence

The user, 2026-11-09 (via the coordinator): "Keep them cave, but add a ticket to add cave variations or props to make caves look
like neighboring culture." Counts from the coordinator's survey of cave rooms with no wall style whose cave neighbours agree.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after the mains, with FEAT.212's cave shell
Blockers / unverified: FEAT.212

## Carried over from FEAT.356 (2026-12-21)

Goblin-town's rock rooms (109550, 116282, 9221, 18154, 119390) show orc dressing (red-eye banners, torches, crude props) on the rock walls; decided by the place's culture rather than per room; the rock stays rock. Capture the five rooms.

## Scope, 2026-12-25: every people's caves, not only orcs

The user, 2026-12-25, on the count that 4 of 210 red-eye wall pieces are drawn: "This might be a general issue everywhere". Measured on the baked world of 25 December (light Python, side_pieces.bin and edges.json.gz): it is general under the ground and not in buildings. Share of a kit's wall pieces hidden behind cave rock or at a joint with it: orcish 95 % (1,989 of 2,080), cut rock (hewn) 96 % (10,572 of 10,923), earth walls about 36 %; dwarven 8 %, mannish 3 %, numenorean and elven 1 % or less. The troll kit has no baked piece at all. Cause: the cave shell replaces the walls (right, ADR 0095) but takes over none of the dressing that was modelled into them (banner, shoring, pillars). So the rule of this ticket must serve every people whose rooms are cave rock (orcs, trolls, cut rock, dwarven cut rock, earth burrows), decided once by who holds the cave. Counts the shell only; pieces hidden for other reasons are not counted. Study: indemma-knowledge readings/orc-caves-2026-12-25/mechanics.md sections 1 and 5.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
