---
id: "FEAT.937"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Ost-in-Edhil worker"
verification: {"visual": "From the decks of 13361 and 13367 six strands show on each hanger and every hanger meets the ceiling"}
topic_plan: "self"
fast_check: "silver_span_smoke"
deep_check: "silver_chains_smoke, deck_one_walk_smoke"
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
stage: "in-progress"
branch: "feat/edhil-silver-span-0101"
worktree: "mume3d-edhil-silver"
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-edhil-silver", "branch": "feat/edhil-silver-span-0101", "started": "2027-01-01T02:02:03Z"}
---

# FEAT.937 — The two Gilded Suspension Bridges hang from silver chains woven round iron rods (13361, 13367)
## Goal and scope

Request: the architect session of Ost-in-Edhil, 2027-01-01 (board 267aac548e18), which quotes the user: "Go on" and "Take over more style designing
please. Do some design, architecture and well, building blocks design instead of opus please". Design: private knowledge 47bd1d7b,
readings/ost-in-edhil-2026-12-29/architecture/prototype/README.md.
Outcome: 13361 and 13367 are drawn as silver-clad suspension bridges: folded slats, a shallow girder, eight hangers of six woven strands round an iron rod.
Depends on: none to land. The open view over the water is FIX.2486.
Constraints: client only, no bake. The Gleaming Bridge 1817 keeps its build. No room id in code. No change to collision, ways, guards, lamps,
ceilings, map or other bridges. Nothing under the slats past 7.85 from midspan, no pier. Every socket meets the ceiling drawn over it.

Fact and owner: new: bridge.hangers, src/runtime/bodies/silver_span.gd:stations

## Acceptance

- 13361 and 13367 show the folded slats and eight hangers; six strands are told apart on a hanger from the deck.
- Every socket meets the drawn ceiling; the chains over the rail go and come with the ceiling.
- 1817 looks as before, and no other bridge changes.
- The rails run where they ran, at 0.62 and 1.08, and stay open where the deck is open.

## Validation

Capture rooms: 13361, 13367

silver_span_smoke, silver_chains_smoke, deck_one_walk_smoke, test_warm_declared, test_fact_owners; then a look from both decks and from above.

## Decisions and evidence

- The look is chosen by the bridge catalogue's material: "silver-clad iron" against 1817's "silver" (the architect approved this wiring).
- Fit, measured in the game on the landed world (storage/topics/edhil-1230/silver-fit.md): the ceiling stands at 3.93 over all 16 points.
- Cost, computed from the same geometry outside the game (storage/topics/edhil-1230/silver_span_model.py): 12,000 triangles for a deck and 10,752
  for its chains, 22,752 a bridge (prototype 29,280, today 624); four batches a bridge against two. Frame cost is not measured yet.
- Differences from the prototype: two metals instead of six materials, the tones are vertex colours; strands of five sides with rounded
  normals; no simpler shape at a distance. The worked grain is a 7% change of tone along each slat.

## Handoff / resume

Updated: 2027-01-01
Commit: feat/edhil-silver-span-0101 @ a520e5fc73, on origin/main 7905a77fa8
Implemented: the whole design without the simpler shape at a distance
Validation: Python modules and lints pass; the three smokes are written and have NOT run in Godot
Next action: independent review, then the three smokes, then the landing gate
Blockers / unverified: nothing has run in the game: compile, look and frame cost
