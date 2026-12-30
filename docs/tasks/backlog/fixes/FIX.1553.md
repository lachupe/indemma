---
id: "FIX.1553"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"visual": "pictures of 7991 east show a whole wall and no open gate from the bakery, no prop in the wall"}
topic_plan: "self"
fast_check: "side piece tests"
deep_check: "gate and bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1553-doorway-shelf-1224"
worktree: "mume3d-refix-g"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-g", "branch": "fix/1553-doorway-shelf-1224", "started": "2026-12-24T18:06:33Z"}
track: "House kit track"
---

# FIX.1553 — A bread shelf stands in the middle of the only doorway of The Bakery, Rivendell (7991): wall props in front of a drawn opening
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In a picture of The Bakery (7991) no wall prop stands in front of a doorway a player can see: the closed east side shows a whole wall.
- No prop stands inside that wall.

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

## Note 2026-12-23

2026-12-23: the shelf (baked slot, east side) follows its own room's data: 7991:east is closed, no exit. The fault: 7990's west exit leads to 95771 in another space, its timber wall with an open gate stands on the same line, and 7991:east lends the line and draws no wall of its own, so the bakery shows an open gate into 7990. Seen in <storage>/perf/sonnet-1223/pics-210/after/bread_shelf.png and in edges.json.gz. Census of wall props in front of a drawn gate: at least 33 in 31 rooms, 28 of them on lent lines (SHELF-7991.md; only 7991 checked by hand). Rule, count of such gates and cure: <storage>/bake-review-1221/checks/morning/PORTAL-BEHIND.md, being read.

## Note 2026-12-23

2026-12-23: 42 closed sides in 39 rooms lend their whole line to a neighbour's side with a drawn opening (script; only 7991 checked piece by piece); 28 of those exits lead away; 7 have a wall prop in front; 17 in Rivendell. FIX.834 says the wall stays whole where its own face has no exit, ADR 0505 gives each stretch one owner. Cure proposed: the closed side lays its own wall about 0.85 into its room; steps 7s and later wake. Waits on the user's word. <storage>/bake-review-1221/checks/morning/PORTAL-BEHIND.md

## Note 2026-12-24

Capture rooms: 7991

## Note 2026-12-24

Branch fix/1553-doorway-shelf-1224 @ 36f7979798, pushed, not offered for landing. Cause: owners_before() lends 7991:east's whole line to 7990's portal side because covered() counts the gate's opening as closed. Change (cure 1, user's word on the cure still pending): side_pieces.walls_back() keys (full-size, lone face, kit, no exit, not low/row, lending to a side with an opening) lay their own whole wall set back behind side_kits.SET_BACK=0.85; applies to every such side, not only 7991; the memo's given records the set-back. Unrun: no tests, gate, bake, import or pictures; T8/T10/T3 on the set-back wall unproved. Open: prop placement assumes a wall face 0.5 from the line (prop_plan.WALL_FACE), so the baked bread shelf (about 0.5 to 2.1 inside the line) will clip a wall reaching about 1.35 in; needs a set-back channel to the game and prop bake before this can land. Steps woken per the PORTAL-BEHIND study: 7s, 7sy, 7k, 8s, 8w, 8, 8o, 8i, 8f, 8t, 8c and followers.

## Note 2026-12-24, the user's word

Asked whether a closed side may lay its own wall behind a neighbour's gate (exception to ADR 0505), the user answered: "Align with house kit session". House kit asked over the board; its answer decides the cure. Not in the bake of 12-24.

## Note 2026-12-24, Rivendell

The user: "rivendell is being reshaped anyway". House kit asked whether its reshaping removes the 17 Rivendell sides (7991 included); the other 25 sides stay open.

## Decision 2026-12-24 (House kit, asked on the user's word)

Yes to the cure: a closed side whose line belongs to a neighbour's wall with an opening lays its own WHOLE wall in its own kit, set back into its own room; the one stated exception to ADR 0505 (write it there). The setback comes from the depth of the owner's piece (0.85 is right for a gate 1.4 deep). The side walls run on to the line so that no gap shows. In a room under 8 m deep across that side: report, do not lay. One rule for all sides, the secret ones first (3883 N, 112399 S, 21673 E). House kit's new Rivendell layout (feat/town-hillside-1224 @ 4da3b46033, next bake) parts 10 of the 14 Rivendell rows it finds and keeps 7991 E, 8046 S, 8057 W, 8057 E; rerun the census on that layout before building. Props must move in with the wall. A blank back on the line was rejected: the gate's frame reaches past it.

## House kit check 2026-12-30

Stays open. The agreed cure (36f7979798, a closed side lays its own wall behind a neighbour's gate) is not on main, and 7991 east has no wall piece in tonight's world.
