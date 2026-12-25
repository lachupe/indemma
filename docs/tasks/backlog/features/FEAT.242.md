---
id: "FEAT.242"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.242 — Troll kit: five pieces and a taller doorway for troll-built rooms
## Goal and scope

The user, 2026-11-12 (decision 4): yes, the troll kit. 287 rooms are built by trolls, 278 walled (179 strong reading): Troll Warrens 117, Trollshaws 70, southern Mirkwood 17, Ancient Broken Road 11, Ettenmoors 10, Moria 10. 230 of them wear cut rock (596 faces of one flat chiselled mine module), 35 the Kenney cave kit, 5 the plain wall, 4 the dwarven kit. The words ask for the opposite: "the rock was shattered by brute force and carted away" (6875), "large holes open where boulders have been removed" (109530), "gouges from pick axes" (109498).

A small troll kit of five pieces standing in for cut rock where trolls built: wall (rock broken out in big ragged scoops), wall-half, variant "earth and sockets", variant "gouged", and a doorway of two leaning slabs under a lintel boulder, its opening a third taller and wider than a man's door. Walls one course higher than a man's hall. The door leaf is the installed rock slab (`prop:cave-door-rockslab`). Defiled and lived-in troll rooms are told by props (bone heaps, filth), not by a second kit; the troll furniture already exists.

Rooms: 278; first look at the Troll Warrens run 6881 to 6839 and the Troll Arena 6867; also 109530 Troll Den. Models: model request row 6 (all new by the 2026-11-12 rule that a fit needing scaling counts as new); Tripo, Meshy fallback; owned by Model generation. Rule: a troll entry in the culture-kit rule (`CULTURE_KITS`), the taller wall height for the kit, the taller doorway.

Depends on `feat/builder-kits` landing (the culture-kit rule is changed there).

## Acceptance

- Troll-built walled rooms (the 278) wear the troll kit, not cut rock; the other kits are unchanged; cut rock keeps the rooms trolls only use.
- A troll doorway is visibly taller and wider than the mannish door beside it.
- The troll kit walls stand one course above the standard hall wall.
- Defiled and lived-in troll rooms show the same kit plus their props.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule tests: troll people to kit, door size. Look at the Warrens run and the Arena in captures. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 5, decision 4.

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: depends on feat/builder-kits landing; troll models (row 6) from Model generation

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
