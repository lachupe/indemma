---
id: "FIX.2474"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ost-in-Edhil worker"
verification: {"scenario": "From 13375 and 13380 the banks lie at the rooms' own level with no dark gap; ground_field_smoke passes on bake1231b's world"}
topic_plan: "self"
fast_check: "bank_storey_smoke, ground_field_smoke"
deep_check: "town_hillside_smoke, storeys_below_smoke, upper_storey_town_smoke, graded_hall_smoke"
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
stage: "handed-over"
branch: "fix/edhil-ground-storey-1231@d90a0ad566"
worktree: "mume3d-edhil-ground"
stage_note: "Full landing gate with the five ground tests passed on the tip, no bake needed, handover_check ok. The review's HOLD asked for proof only; not reviewed again since. Looked at in pictures of the fix before the merge."
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-edhil-ground", "branch": "fix/edhil-ground-storey-1231@d90a0ad566", "started": "2026-12-31T18:23:11Z"}
---

# FIX.2474 — A place with a cave shell presses open storey-0 ground to -9 m: stream bed in 13375 has a gap (ground_field_smoke)
## Goal and scope

Request: the user, 2026-12-31 16:05, asked whether bake1231b may land with ground_field_smoke postponed to a new ticket and whether the fault may be fixed on its own branch: "Land, continue, work on it".
Outcome: the ground round an upper open room lies at its own height; game code only, no bake.
Depends on: bake1231b (the test banks_match and the stream beds).
Constraints: a wall walk still cuts the land down to its town (FIX.71); banks and stated hillsides keep their level (FEAT.259, MAPEDIT.1567).

Fact and owner: window.storeys

## Acceptance

- From 13375 and 13380 the stream's banks are drawn at the rooms' own level, with no dark gap along the water's edge.
- ground_field_smoke finds the bank of 13375 drawn where the feet stand.
- A wall walk over a town still shows the town below it.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Cause and fix 2026-12-31

MapWindow.surround_storey() returned the town's lowest storey (-2) for a body on storey 0, so FrameLand.drawn_heights() pressed all land of higher storeys down to -9.05; the same on main before bake1231b. Fix on fix/edhil-ground-storey-1231 (game code, no bake): the land is not cut under the highest open ground at or below the body. It also raises the ground in Valinor, the Old Castle (storey 1), the mountain alley 7808-7810 and Fornost's 3980; Rivendell, Tharbad and Lorien keep theirs. Independent review: storage/topics/edhil-1230/review-2475.md, no fault in the rule, proof in the game still owed. FIX.2475 was the duplicate.

## Pictures 2026-12-31

With the fix (storage/topics/edhil-1230/fix2474-1231 and fix2474b-1231): 13375's gap is gone, banks and river lie at the rooms' level; Valinor 1782 and the Old Castle 3997 show no holes. Left over, not of this fix's rule: dark openings along the foot of the hill over the caves, seen from above, also from 13386 whose level the rule does not change (landed picture to confirm); the rapids' foam is much too strong; square pieces of bank and foam do not join at the stream's south end.
