---
id: "FIX.1292"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House Kit New"
verification: {"visual": "Each occupied stretch has one owner. Preserve hand grouping, special homes, open yards, irregular plots and every true way. No isolated door or roof over a yard."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare plan membership and way spans on a half plot, shared row, independent neighbours and an explicit one_roof."
deep_check: "Walk Hummock Lane and the Pony block through reload and compare visible walls and cutaways to the exported plan."
requests: ["a249447102492a7185a51ae917251fe1"]
track: "House kit track"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "handed-over"
branch: "fix/1292-thirty-houses-1231@b6339e4e48"
worktree: "mume3d-hk-oneplan"
stage_note: "gate on 7eb927c741 (same tree): 8 of 8 game tests, 31 of 32 Python modules; the elven roof test waits for the shared bake with the user's word"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-oneplan", "branch": "fix/1292-thirty-houses-1231@b6339e4e48", "started": "2026-12-31T15:23:47Z"}
---

# FIX.1292 — Resolve house footprints, openings and roofs from one plan including partial plots
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Resolve house footprints, openings and roofs from one plan including partial plots. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FIX.1291. Cases include MAPEDIT.1482, 1486–1488 and 1496–1503.
Capture rooms: 117690, 117710, 119462

Fact and owner: building.one_house in bake/planes/building_fronts.py.

## Acceptance

- Each occupied stretch has one owner. Preserve hand grouping, special homes, open yards, irregular plots and every true way. No isolated door or roof over a yard.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Compare plan membership and way spans on a half plot, shared row, independent neighbours and an explicit one_roof.

Deep check — Walk Hummock Lane and the Pony block through reload and compare visible walls and cutaways to the exported plan.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

2026-12-20 local prototype. 73bb3ccbc5 derives footprints from explicit groups and actual plots. f8775742ce separates three open plots and registers three hillside homes from recorded ways. 5ea7644464 seats the upper floor on unequal outer walls. Front gaps measured 1.65 m at the Pony and 1.20 m at the stable. The loaded walkthrough checks contact and return. Partial sides stay clear.

2026-12-20 engine work, local prototype. 39cf02137b excludes four Highbluff rooms under rock. 843232e3a4 and d196dc1f7b replace the painted door with an independently moving leaf assembly on the recorded way. The same aperture drives jambs, hinge and leaf count. A change to a portal way requires regenerating its kit. The offline trip through 15104 south and 15120 north exercised both sides.

2026-12-20 local engine prototype. 3cdea11b40 removed the independent finish registry. One accepted plan now supplies roof, wall faces, lining, retaining treatment and yard adjacency. A displaced member rejects the whole plan and duplicate claims reject both candidates. 8947211855 seats the complete roof from shared wall records before any room streams in. The stable east and west supports need opposite terrain corrections of 0.30 m. The 18-visit check compares the calculated supports to loaded walls within 5 mm.

2026-12-20 local prototype. 66bf3f9443 removes a second exterior owner from fully planned miniature storeys in the active frame. Before this change the guard tower shell blocked all 39 sampled passage lines on approach and return while navigation succeeded. See storage/house-arches3.log and house-seven.log. Retain the original miniature when travelling in other frames.

2026-12-20 local prototype f3a577b0b0. Removing the miniature alone left an upper floor suspended. The wall mask still expected a model over seven rooms. Resolve the visible four-room storey once for the shell, sides, supports and leaves. Checked storage/bree-storey1/tower.png, inside.png and return.png. The ground floor supports the upper, the arch remains open and the same outside wall returns. The new shape is a broad house. It needs a more convincing tower design. The barracks frontage and banks remain visually incomplete.

2026-12-20, local prototype a7ed1c322c. Frame and jambs for a planned wall now derive from the way window and floor. Existing discovery and command handlers retain the leaf. The all-room sweep caught a 0.30 m mismatch beside a miniature. The approach now retains relief there.

2026-12-20, regenerated prototype only. 5347dc1027 used the existing own-cell fit on the three barracks rooms. The solver previously put the entrance in the wrong half of the enclosing box. Placement guard returned zero disconnected exits. In the second preview, 14 offline trips passed 1103 checks including the Training Grounds and nested courtyard. Preserve the final in-game review.

## Handoff / resume

Keep open for visual verification, independent review and the user’s prototype check. See the [walkthrough](../../../plan/house-kit-track.md#bree-overnight-work-2026-12-20).

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: fixed in code and baked data, nothing seen in the game yet. Closes after one look on the landed build (view in the House kit capture list).

## Note 2026-12-22

2026-12-22, House kit: 15104 south (outside, backyard) is a hidden, covered face of the way into 15120, yet the building's kit front hangs its plank door there (outer_crowns.py portal_plan() asks for no secrecy). To check in the game with discovery on: does the front show a door nobody has found? ADR 0504 wants the cover unless the words name the door openly.

## Covers, player report 2026-12-22

The user in play, 2026-12-22, version 0.3.0, at Hummock Lane (117710), verbatim: "this ugly cover of this type of houses got to be fixed. Both the color, the simplistic structure and the fact that it has this tearing on the left side"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| a249447102492a7185a51ae917251fe1 | 117710 | this ugly cover of this type of houses got to be fixed. Both the color, the simplistic structure and the fact that it has this tearing on the left side | <keep>/finds/request-pictures/a249447102492a7185a51ae917251fe1.webp |

## Note 2026-12-30

The user, 2026-12-30: 'My original question and original will came from the hundreds of bugs because the old city kit djust disassembled, the roof did not fit and was flying etc. So the same code builds the new models? The same bugs are possible with the new kit?' House kit's answer: yes, walls are still laid per room side and most old roofs apart from them. Count on world-dbe85e8a (tools/house_drawers.py): roof_older 498 places, 609 rooms, 47.0 percent of roofs. Goal set by House kit from these words and told to the user: one plan per building with walls, corners, doors and roof made together, then the wall-by-side and old lid code goes. Order: old roofs (houses and farms, then inns, temples, towers), other buildings with panel walls, built halls underground, code. Pictures of the first houses go to the user before the rest. Study: storage/topics/one-plan-1230.

## Note 2026-12-31

31 Dec, review of the 12 pilot houses @ 2348e5b340: fix first. One repeated thatched house whatever the words say (shed, stable, tiny hut); the ground wall still hangs per room side and can fall back to the old panel. Being mended: ground wall poured from the same plan with no fallback, looks from each room's words, outside equal to inside, a smoke over the 12. Review: storage/topics/one-plan-1230/REVIEW.md.

## Note 2026-12-31

The user, 31 Dec: "Make old an exception. Only in the allowed places. Where they stand right now, and run the list of exceptions to zero". Built on fix/1292-old-kit-exceptions-1231: a list of the places that may still draw old roofs, room-side panels or cut-rock walls; anything else asking for them is an error and stops the release; the list may only shrink; a house with a plan has no old version behind it.

## Decision 2026-12-31 landing

Asked whether the 41 one-room houses can go into the game now, with the failing elven roof test put off until the next planned bake, the user answered: "Yes".

## Note 2026-12-31

Follow-up, small: 649's stone foot on the side it shares with 650 (0.46 m open at two corners), 650's floor up to that shared line, and the test over both.

## Note 2027-01-01

2027-01-01. User “Review current work, review grey havens and in general houses without doors.” Opposite case to concealed framing. At cb0ed92228 and 15326f9d2e six exterior plans force a blind front for a door assigned to the model. Check 12198 south, 13150 south, 11288 west, 649 north, 16852 east, 3131 south in Discovery off, on before and after finding, reopen and reload. Expect a concealed wall or appropriate painted door per ADR 0504 before discovery and a working model leaf after. Check secondary 12198 west and 11288 east independently. No standard replacement leaf on the ruined inn, Elostirion or thicket until separately checked. Evidence storage/topics/buildings-study-1231/door-review/{model.log,havens-blind.log,blind.log}. Grey Havens 1637 west is an open route to Small Library 1697, preserve it. No game change.
