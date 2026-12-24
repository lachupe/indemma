---
id: "FIX.1120"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "7e020ce61d33 2026-12-20"
requests: ["05102f786e267069f47e6a8f43737688"]
visual_proof: {"landed": "7e020ce61d33 2026-12-20", "scope": "9a20377bf177a3dc65b7002f78d35f932412f28c2b0994f99f60ebb9defbcbbb", "cameras": ["1158|617.3:2.42:622.28:114.9:-2.4"], "pictures": ["<keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-player.png", "<keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-play-north.png", "<keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-play-south.png", "<keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-overview.png", "<keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: at Sandy Ground (1158) the big tree now has a rounded canopy seated on and around its trunk, not a stretched flat slab floating off to one side (1158-player, 1158-play-south, 1158-overview)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# FIX.1120 — A tree's canopy stretched flat and floating over Sandy Ground (1158): the flying platform
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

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

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| 05102f786e267069f47e6a8f43737688 | 1158 Sandy Ground | "This flighing platform has to go" | `<keep>/finds/request-pictures/05102f786e267069f47e6a8f43737688.webp` |

Arrived 2026-12-12T10:30:35Z, install 10947ad3, client 0.2.0. Picture: a tree whose canopy is stretched into a long flat slab, far wider than tall, held level in the air beside its trunk, a branch running through it.

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2210.json):

> The canopy is still where it was

## Round 2 state note (2026-12-19, handed back unfixed)

Why the first fix missed: c834b757cf reshaped RoomTrees.build_tree_crown (the runtime crown). The picture is not that crown.
The room is 1379 Up in a Tree (aloft, above 1378 Among Long Grass at cell 67,-76,1, over open field). room_nodes_probe
(--map=data/map --room=1379) shows a Deck (RoomTrees.build_deck) 15.9 x 15.9 m of planks at the storey's floor, a Tree mesh
19.3 m wide, a single TreeLeaves clump and no TreeCrown. The baked side canopy (bake/side_pieces/side_canopy.py lay(): every
aloft side gets a straight 16 m hedge of leaf clumps in two layers at floor+0.8 and floor+2.7, plus a horizontal limb along the
side, lifted to the platform) surrounds the deck. Seen from 1158 that box of deck and leaf hedges is the flat slab with a branch through it,
floating beside the runtime trunk, which stands at a corner (5.7, 5.7) when the room is not raised over aloft neighbours.
Two crown writers exist side by side (the bake's side canopy and RoomTrees' runtime crown). Over open land the square deck
plus straight hedges can only read as a platform.
Needs: a design call (what an aloft room over open land looks like: one crown writer, centred on the trunk, rounded, the
deck hidden in it or smaller), a bake change in side_canopy.py and RoomTrees, and a package bake to judge it. Workers do not
bake, and both earlier fixes were never seen in a picture. Next: refine (Fable ruling), then one worker plus a coordinator bake.

## The user's answer 2026-12-19 (design call)

The user's words, 2026-12-19, to the Laptop stabilization session:

> The upper platform should not be visible at all, i guess. We probably need some special tree model, well sized one, with a platform in its branches. When you go up, the model is hidden and the platform shown instead.

Decision: from outside (and from the room below), an aloft tree room over open land draws as one tree model, sized for the place, with a platform in its branches; neither the square deck nor the bake's side-canopy hedges are visible. When the figure goes up into the aloft room, the tree model is hidden and the platform (the room's deck) is shown in its place. One writer for the crown: the side canopy (`bake/side_pieces/side_canopy.py`) and the runtime crown (`RoomTrees`) do not both draw it.
Next: check the made models first (houses_treehouse, single_tree_hollow_old, mapedits_b_tree_trunk_giant_chamber, instance_bee_hollow_trunk; keep/meshy); mark ready / fit / new. If none fits, add a row to the model request file (purpose, place 1379 Up in a Tree over 1378/1158, size, tone, culture) and ask the user before any paid generation. Then one worker: swap rule (outside: model; inside: deck), drop the second crown writer, and a coordinator bake.

Reuse check (2026-12-19, Laptop stabilization, by file and words only, no render yet):
- The place: 1379 Up in a Tree, area the Road to Grey Havens (Eriador, not Lorien), terrain FOREST, over 1378 Among Long Grass (FIELD); a CLIMB way down, and a HIDDEN door "hole" to 110034 (Smugglers Burrow), which the model must not give away.
- `houses_treehouse` (assets/props/meshy-houses/Treehouse.glb): a tree with a house in it; candidate, needs a render to judge size and whether it reads as a platform in branches rather than a cabin.
- `Talan_Mallorn` (assets/props/meshy-instances/Talan_Mallorn.glb): elven talan of Lorien; wrong culture for the Road to Grey Havens.
- `building:tree-trunk-giant-chamber`: a giant trunk with a chamber, no platform; does not fit.
Next: an off-screen render of houses_treehouse on the test machine; ready / fit / new. If new: a request row (an old broad Eriador oak or ash, a plain plank platform in the lower crown, no house, muted, sized to stand over one room cell) and the user's yes on the price.

## Round 3 (2026-12-19, worker on the edit machine): the user's design call built

Model verdict: `houses_treehouse` does NOT fit. Off-screen stills on the test machine (tools/blender/render_views.py, 2026-12-19):
it reads as a tree with a platform and rope ladder in its branches, 10.4 x 8.3 x 11.7 m, platform 4.79 m over the foot (one storey),
but a cabin with a door stands on the platform and the leaves are bright cartoon green. Not cut (generated models are never cut).
Request row `building:tree-platform-eriador` in docs/model-requests.md (P1, requested, waits on the user's yes on the price) and
data/things/building/tree-platform-eriador.json. Nothing generated.

Rule (ADR 0432; facts.json `tree.aloft_model`, owner bake/shared/aloft_tree.py:tree_model):
- A lone room up a tree (in found.json `bake.aloft`, no other such room in a cell beside it on its storey; 62 of 94 today, 1379 among them)
  gets the room fact `tree_model`: the piece named by data/props/aloft_tree.json, only while that piece is installed.
- The side canopy lays no leaves round it (side_canopy.lay on a record with `tree`); the game stands the model (RoomTrees.build_tree_model,
  scaled so its platform meets the deck, its foot on the ground under the room) and hides the deck; with the figure in the room
  WallFade.update_tree hides the model and shows the deck (RoomTrees.show_up), as FIX.903's trunk fades when inside.
- One crown writer: the game's own crown (TreeCrown, TreeLeaves of RoomTrees.build_tree_crown) is removed; rooms up a tree beside
  another keep the side canopy and the game's trunk and boughs. tests/test_aloft_tree.py forbids the old crown in src/.
- The model is data: aloft_tree.json names `houses_treehouse` as a stand-in for this landing (asked of the stabilization session);
  the requested model drops in by changing that one value once installed.

Tests: tests/test_aloft_tree.py (any made-up lone/joined rooms, the canopy, the forbidden crown), tests/aloft_tree_swap_smoke.gd (swap),
tests/terrain_smoke.gd check_tree_drawn (built rooms up a tree).
Unverified until the coordinator's bake and a look: the model's height and size at 1379, whether a storey cut hides it from 1378,
Lorien's lone flets drawing the same Eriador stand-in (a per-culture choice is open), the model's tone under the palette.

Hand-over 2026-12-19: claude/fix-1120-tree-platform-fe48e1 @ 1e5063711c543fbdf99a98a4147be1b563fea570; quick_gate PASSED on the test machine
(python 37 modules; aloft_tree_swap_smoke ok, 5 checks), handover_check ok, reds shared with main: none; NEEDS BAKE. PLEASE LAND sent to the coordinator.
Next action: the coordinator's package bake, then a look at 1379 from 1158 and from inside. Model: the user's yes on the price for building:tree-platform-eriador,
then change data/props/aloft_tree.json `model` (and `platform`) to the new piece.

HOLD 2026-12-19: the stabilization session asked to wait for the user's choice between the stand-in houses_treehouse (a) and the new model (b); HOLD sent to the coordinator. Only data/props/aloft_tree.json `model` is left.

The user's choice 2026-12-19 (via the stabilization session, shown the treehouse_quarter still with its hut, door and bright leaves): "Oh, yeah, use that one". houses_treehouse is the stand-in in data/props/aloft_tree.json (already on 1e5063711c); building:tree-platform-eriador stays requested, waiting on the user's yes on the price. Hold lifted; PLEASE LAND sent again for 1e5063711c543fbdf99a98a4147be1b563fea570.

## The user's answer 2026-12-19 (stand-in reach)

Asked whether Lórien's lone flets should also get the houses_treehouse stand-in (branch claude/fix-1120-tree-platform-fe48e1 @1e5063711c applies it to every lone room up a tree), the user answered: "Yes, Lórien too". The stand-in covers every lone aloft room, Lórien included, until the requested model(s) exist.

Correction, same day: right after "Yes, Lórien too" the user wrote "or wait, keep the mallorn". Lórien's lone flets keep their mallorn (today's look); the houses_treehouse stand-in is for lone aloft rooms outside Lórien only. This supersedes "Lórien too" above.

## The user's answer 2026-12-19 (scaling)

Asked whether the houses_treehouse stand-in may be scaled so its platform meets each room's deck (one size would leave the platform below a higher deck), the user answered: "ok, do the scaling." The stand-in is scaled per room so its platform meets the deck. This is a stand-in exception to the no-rescaled-fits rule; the requested building:tree-platform-eriador model is made at its own size.

The user, 2026-12-19, on Lorien (via the stabilization session), in order: "Yes, Lórien too", then "or wait, keep the mallorn".
Lorien keeps today's look: data/props/aloft_tree.json `kept_areas` (Lorien, the Lorien Surroundings); test in tests/test_aloft_tree.py.

ADR 0212 architecture review (fresh reviewer, side-session notes review-fix1120-adr0212.md): blocking items fixed: aloft_tree.json is an
input of the rooms step and the side rows (bake/folders.json) and bake_inputs; the side keys sign the model and kept areas; "installed" is the
piece's row in imported_pieces.json (no disk check); the decider and the one found.json bake.aloft reader live in bake/room_rules/aloft_tree.py;
stacked rooms up one tree are not lone; the platform height is carried in the room facts (`tree_platform`), so the game reads no JSON. The
coordinator verified and resolved the advisor checkpoint. bake/recipe.py is not touched (not R3).

Hand-over 2026-12-19 (final): claude/fix-1120-tree-platform-fe48e1 @ 7e020ce61d33810ce8e97b25d202571fafb471ec; quick_gate --landing PASSED
(713 Python modules, 6/6 Godot tests), handover_check ok; user report 41989bc3f219; PLEASE LAND with the Owner block sent. Open with the user:
whether the model is scaled to meet each deck (the code scales it today).

## Independent review

Reviewer: ADR 0212 reviewer 7a01032b, 2026-12-19. Handed over at 7e020ce61d; the message names no separate SHA for the review. That is the landed commit. Verdict: LAND, in a review of the ownership rule (ADR 0212). Original: status board, message 67987a3d7527, from agy-463d.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 05102f786e267069f47e6a8f43737688)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-player.png
- <keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-play-north.png
- <keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-play-south.png
- <keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-overview.png
- <keep>/finds/after-pictures/FIX.1120/2026-12-24-1158-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
