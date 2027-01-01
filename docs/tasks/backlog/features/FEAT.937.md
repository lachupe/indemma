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

- Independent review, 2027-01-01, of a520e5fc73 (storage/topics/edhil-1230/937-review.md): HOLD. The shoes' tops lay within the walk's clearance
  under the slat gaps, and the hanger shoe shared a plane with the girder's side; both numbers came from the prototype. Mended in 425a256a45: both
  shoes are 0.093 high with their top at -0.143, and the hanger shoe is 0.392 long. The walk rule, copied outside the game, finds 0 of 905 points.

- First runs in Godot, 2027-01-01, on 425a256a45, all passed: silver_span_smoke (17,710 checks), deck_one_walk_smoke (75 decks), silver_chains_smoke
  (2 hung bridges, 1 plain: every socket meets the drawn ceiling). Build time headless: about 6 ms for a room's chains once, then cached; about
  20 ms for the deck, normally made while loading. Logs: storage/topics/edhil-1230/silver-smokes.

## Handoff / resume

Updated: 2027-01-01
Commit: feat/edhil-silver-span-0101 @ 6fe1f2c4e2, which is 425a256a45 with origin/main d03b89468c merged in
Implemented: the whole design without the simpler shape at a distance
Validation: the landing gate passed on 425a256a45 (8 smokes, 12 Python modules). On the merge only the facts, uid, warm, tiers and names modules ran;
main changed none of the scripts this branch touches
Next action: the coordinator says whether the package's own gate covers the merge; the first look
Blockers / unverified: the look and the frame cost; no picture has been taken
