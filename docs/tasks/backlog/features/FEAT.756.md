---
id: "FEAT.756"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"
verification: {"test": "13 against 13 and three sides on made-up floors: halves, front line only who is hit, a rescue swaps, nobody walks for hitting"}
topic_plan: "docs/plan/combat-track.md"
fast_check: "crowd_smoke, fight_wells_smoke, combat_smoke"
deep_check: "bridge_deck_crowd_smoke"
review: {"reviewer": "independent review agent of session Combat, 2026-12-25", "model": "opus", "day": "2026-12-25", "sha": "4d8a607b165f", "verdict": "land", "check": ["crowd_smoke", "bridge_deck_crowd_smoke", "fight_wells_smoke", "combat_smoke"], "source": "storage/topics/crowd-review-1224/review-756-final.md", "topic": {}, "recorded_by": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"}
implementers: ["2ece7520-b2f5-598d-a6fa-ca017a4c0762", "Playing area", "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"]
stage: "handed-over"
branch: "feat/756-battle-line"
worktree: "mume3d-combat3"
stage_note: "Reviewed (LAND), gate on the tip; no bake. Follow-ups FIX.1727, FIX.1728"
assignment: {"session": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "name": "ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c", "machine": "archalpha", "worktree": "mume3d-combat3", "branch": "feat/756-battle-line", "started": "2026-12-25T12:07:35Z"}
---

# FEAT.756 — Battle line: sides, tanks in front, casters, shooters and assisters behind, the rescued thrown back
## Goal and scope

Request (the user, 2026-12-24, in the crowd review):
> About battlelines, in general yes.
> If possible, we need to show who is "tanking"
> Tanks, who get hit, stand in the front.
> Casters, shooters, assisters, stand behind.
> The other important concept - who is engaged and who is not.
> Who gets rescued, is thrown behind the lines.
> Who hits, or gets hit, gets engaged.
On the recommendation "Sides: yours on your half, the enemy opposite, and a third side on the flank. Fighters meet in the middle.": "agreed".

Correction, the user, 2026-12-24, later the same day:
> This is not class dependent. Everyone may be in the backline. Warriors starting with a bash for example.
> So this is more about the finding out - is someone tanking (getting hit, look shows Someone is here fighting X, then X is on the frontlines), or is someone getting hit in front of our lines - then he is tanking.
> The rest doesnt mean much, someone might hit, diseangage, bash dis and still stay disengaged etc
And: "place fighters in lines".

Outcome: in a fight each side keeps its half of the playable area and faces the other. Two lines a side: whoever is being hit (someone's `fighting` names him, or a blow lands on him) is in front; everyone else is in the back line, whatever his class and whether or not he hits. A rescued one goes behind the line, the rescuer takes the front.
Depends on: FEAT.757 (one floor for fighters), FIX.1640.
Constraints: sides are asked of FriendRules (src/runtime/session/friend_rules.gd), never decided again. A mob of no known side that attacks both is a third side. Who fights whom: Room.Chars `fighting` (RoomOccupantsFight.engaged_foe()).

Plan: [combat track](../../../plan/combat-track.md)

## Acceptance

- 13 against 13 in an open room: no one stands in the other side's half except in the front rows.
- Whoever is fought by at least one stands in his side's front line; anyone nobody hits stands in the back line, a warrior who bashes or hits too.
- Hitting, disengaging and bashing again moves nobody between the lines.
- After a rescue the rescued one stands behind the rescuer.
- Three sides: the third stands on a flank, not mixed into either.
- Who tanks can be told at a glance.
- One joining or leaving moves only those whose row changed.

## Validation

Test-only checks on made-up floors: crowd_smoke (13 against 13 and three sides: halves, front and back line, one coming or going), fight_wells_smoke (who is hit is in front, hitting and bashing move nobody, a rescue swaps the two, narrow decks), combat_smoke (the rescue as MUME tells it). Deeper: bridge_deck_crowd_smoke on the real map. Then pictures for the user before the landing.

## Decisions and evidence

- Measured 2026-12-24 (made-up floors, headless, 25 figures and the player): standing and ungrouped, 21 of 25 have their nearest neighbour on another side; in the fight the middles of the two sides are 0.1 to 0.9 apart. Probes: `<storage>/topics/crowd-review-1224/`.
- Today a rescue only plays a dodge (CombatStates.on_rescue()).
- The user, 2026-12-24: the line depends on being hit alone, not on class or on hitting. No role of caster or shooter is guessed.
- Open: how long after the last blow a tank keeps the front, so that nobody walks to and fro; how tanks are marked besides their place.

## Handoff / resume

Updated: 2026-12-24, Europe/Berlin
Commit: none
Implemented: none
Validation: none
Next action: pick up in the order of the plan
Blockers / unverified: the open points above

## Low findings left open by the FIX.1640 review, 2026-12-24

N1 room_occupants_drawn.gd: with more than 52 listed, picking late-listed opponents in turn can fade each out and in. N2 combat_director.gd on_picked(), pick_opponent(): '+N more' can be one off until the next room, group or panel event. N3 inventory.gd: the people list keeps its old row order after an order-only look; the command sent is right. N4 room_chars.gd _looked stays set after a Room.Info with no Set: a fresh corpse may fade in 0.6 s, not 1.8 s. None blocks FIX.1640; to be settled with FEAT.756, which changes the same files.

## Findings of the FEAT.757 review to settle here

Findings of the FEAT.757 review, 2026-12-24, none blocking. (1) An outdoor ramp or ledge without a measured zone can still have people off it: ticket FEAT.768. (2) room_occupants_crowd.gd:23-28: after a fight the size stays down while nobody leaves (deck 1.4, 26 people: 0.95 though 1.00 fits). (3) few_as_ever in crowd_smoke compares the new layout with itself; real bridges are tested with 14 standing, not 26. (4) 52 in pairs on a 2.0 deck: about 0.1 s once on entry or view change. (5) A floor with no legal place repeats the full search at each relayout. (6) RoomOccupants.spot_count() is dead code; mount bodies are not checked against other bodies; first person mid-fight saves the fight's zoom as the player's (camera_controller.gd:784, older than this ticket).

## Decided at pickup, 2026-12-24, by session Combat, not by the user

(a) A figure keeps the front while someone's fighting names it and for 10 s after the last of that or the last blow on it, so nobody walks to and fro; a rescue ends it at once. (b) The place is the mark of who tanks; no icon, ring or number is added before the user has seen the lines. (c) The lines are laid round the player's own place: hit, he is part of his front line; not hit, the front line stands before him. He is not walked about by the lines. (d) People who take no part and are on no side keep their places off the lines.

## The user on the first pictures, 2026-12-25

Verbatim: "From what I see the zooming needs to be more aggressive, and spacing between the single chars a bit bigger. We need to keep in mind that the ones who hit each other (or different people!) need to be grouped! A hits B, B hits C, C hits D, D hits A". Read by session Combat as: the camera comes closer in a fight; more room between figures; within the two lines, everyone linked by blows, chains and rings included, stands together as one knot, the knots apart from each other. The lines and sides stay.

## State 2026-12-25, 05:30

Built at 392466c27b, gate passed, not reviewed since the HOLD at 547600db23, not landed. Waits for the user's look. Open: bridge 3184 leaves much of its deck empty while both sides pack. Session Combat paused; hand-over: storage/topics/crowd-review-1224/HANDOVER.md

## State 2026-12-25, 12:50

The user on the pictures: "Looks better, implement like that, we will test" (the whole deck is floor, the heap counts only while something lies there: ADR 0557). Main merged. Brandywine Bridge 13 on 13: 328 places for 141, spacing 0.80 to 0.90 for 0.60. The lines pass the player only near a deck's end, and everybody gets smaller before a line is given up. Smokes pass at 4d8a607b16. Next: independent review, landing gate, PLEASE LAND.

## Independent review 2026-12-25 · 4d8a607b165f · independent review agent of session Combat, 2026-12-25

- reviewer: independent review agent of session Combat, 2026-12-25
- model: opus
- day: 2026-12-25
- sha: 4d8a607b165f
- verdict: land
- check: crowd_smoke, bridge_deck_crowd_smoke, fight_wells_smoke, combat_smoke
- remaining: two rare follow-ups filed as P3 tickets
- source: storage/topics/crowd-review-1224/review-756-final.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c

## Independent review 2026-12-25 · 4d8a607b165f · independent review agent of session Combat, 2026-12-25

- reviewer: independent review agent of session Combat, 2026-12-25
- model: opus
- day: 2026-12-25
- sha: 4d8a607b165f
- verdict: land
- check: crowd_smoke, bridge_deck_crowd_smoke, fight_wells_smoke, combat_smoke
- source: storage/topics/crowd-review-1224/review-756-final.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c
