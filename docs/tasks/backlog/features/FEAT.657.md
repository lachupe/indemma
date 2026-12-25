---
id: "FEAT.657"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_cave_shell_trunk.py passes: every trunk rule holds on made-up rooms and on the shipped map's trunks"}
topic_plan: "self"
fast_check: "python3 -m pytest tests/test_cave_shell_trunk.py"
deep_check: "tools/quick_gate.sh --landing"
landed: "fb64f151d5 2026-12-18"
implementers: ["933a3b65", "c67ccd5f-3872-563f-9b98-3787ef7966cf", "fixer-657-outside"]
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.657 — Rooms inside a tree trunk are round wooden hollows of the cave shell, along their trunk: a lying trunk a tube, a standing trunk a shaft
## Goal and scope

Request: the user, 2026-12-17, after a discussion with the House Kit session, on the rooms "inside a trunk" and "inside a tree",
"which obviously have round walls of wood":
"* Round tunnels inside a tree: use the cave system with an improved formula. The kit builds from straight boxes and roof shapes, and
nature has no straight lines. The cave shell already makes organic tunnels. It would need a round, tube-shaped cross-section, a wood
material with grain and growth rings, and tighter bends.
* Rooms hollowed inside a trunk: also the cave system, as a round wooden chamber. Murals there would follow the same bay rule as on cave rock."
Then: "For such rooms it is important to understand the direction of the trunk". Then: "Just create a ticket and possibly work on it".
Outcome: every room whose words put it inside a tree's trunk is drawn by the cave shell as a round wooden hollow laid along its trunk:
a lying (fallen) trunk is a horizontal round tube along its axis, a standing trunk a round vertical chamber or shaft through its
storeys. Rooms built in or on a tree (a tree house, a cabin built in a trunk, flets, talans) stay the house kit's.
Depends on: FEAT.453 (the shell's form "tree", wood and bark surfaces, tone.trees_of_frame(); step 4 on feat/453-step4-rocks-1217).
Constraints: no straight lines in nature; one owner per surface (FIX.793): the hollow's outside is one drawer's (a lying trunk's log on
the land, a standing trunk's tree model), never a second wall; the cave shell is the one drawer of natural hollows; FEAT.453 7b
(tree-nest rooms are silk tubes) stays its own step.

Fact and owner: new: room.trunk (whether a room is inside a tree's trunk, lying or standing, and its trunk's axis); room.hollow
(open, FEAT.453 7b) is its neighbour.

## Acceptance

- A room is a trunk hollow when its name or words put it inside a tree's trunk (inside, within, hollowed, the belly of a tree, trunk,
  oak, willow, mallorn), and not when it is built in it (planks, walls erected, a cabin, a house) or is only on or up in a tree.
- Its trunk lies when the words say fallen, lying or horizontal, or its trunk rooms are joined by level exits with none up or down;
  else it stands. A lying trunk's axis is the line of its level exits through its rooms (a chain: the line through their places); the
  words' direction ("fallen westwards") names the root's end. A standing trunk's rooms joined by up and down are one shaft.
- Every trunk hollow is a cave-shell room whatever its sky (a forest room above the ground too): no kit wall, house model or open sky
  around it.
- A lying trunk: a round cross-section across its axis (the floor curving up into the walls and the roof), tighter than a cave
  passage, widening and narrowing where its words say ("rather tight here, but seems to expand towards the west"); the end faces show
  growth rings; grain runs along the axis.
- A standing trunk: round in plan, the shaft open through the storeys its up and down join (107263 under 107264 is one trunk).
- Wood with grain and bark (FEAT.453's wood and bark), never a flat colour.
- Murals in a trunk hollow follow the cave rock's bay rule.
- The hollow's outside is drawn once: a lying trunk's outer face is the log seen from the land; a standing trunk's hollow stands inside
  its tree's trunk with no bark face through it.

## Validation

Rule tests (tests/test_cave_shell*.py): the reading on made-up rooms (inside / built in / up in; fallen / standing; axis from exits);
a lying trunk's section is round across its axis and closed; a standing shaft is open through its storeys; no trunk hollow gets a kit
wall. Pictures after the package bake, the whole room, from inside and outside: 106928 (lying, E-W), 109118/109119 (lying, crossing the
crevice), 105637 (standing), 107263/107264 (one trunk, two storeys), 553.

Slice 1 (the reading only, nothing drawn): tests/test_cave_shell_trunk.py, i.e. test_cave_shell_trunk.py holds the words, the lying/standing
rule, the axis and root on made-up rooms, and the same rules over every trunk the shipped map's words make. The pictures above wait for slice 2.

## Decisions and evidence

- Census 2026-12-17: <storage>/topics/tree-hollows/census-1217.md. About 45 rooms are inside a trunk: about 10 lying, about 20
  standing, about 10 built in or on a tree (house kit). Of 29 checked, 8 are shell rooms today (underground TUNNEL rooms: 106275,
  106924, 106925, 106928, 107236, 105332, 105371, 105637); the other 21 get the mannish kit's walls, a house model or the open sky
  (97154, 17281, 9211, 113269, 553, 110034, 121459 ...).
- The shell already has the form "tree" (round in plan, a high round vault) and wood, bark and web surfaces (FEAT.453 step 7).

## Handoff / resume

Updated: 2026-12-18 CET (Unfinished topics, handed over)
Commit: slice 1 landed on main bb08e536f8, in release bake bake1218b (b8e0ca24d7)
Implemented: slice 1, the reading (fact room.trunk, tone.py trunks_of) and its rule tests
Validation: tests/test_cave_shell_trunk.py; the landing gate
Next action: slice 2: the outside's one owner (a lying trunk's log on the land, a standing trunk's room inside its tree model), then shell membership at MasonryRule.drawer; reading fixes in <storage>/topics/tree-hollows/slice1-notes.md (107264 rejected so 107263 stands alone; 113982 and 105144 missed; 113983 reads standing)
Blockers / unverified: shell membership needs the outside drawn first; branch feat/tree-hollows-1218 is superseded, do not land it

### Slice 1, 2026-12-17

- Done: the reading, one owner. Fact `room.trunk`, owner `bake/cave_shell/tone.py:trunks_of`, over {room: (name, desc, exits,
  plan place)}. `trunk_of_text()` reads a room's words: a trunk hollow where they say inside, within, hollowed out, the belly or
  the hollow of a tree (TRUNK_INSIDE), not where something is built in it (planks, erected, cabin, house, home) nor where it is on or
  up in a tree (flet, talan, platform, perched, up in a tree), not where the tree is only seen (beside, around, glimpses, from within).
  `tree_of_text()` reads the same TRUNK_INSIDE (its TREE_INSIDE is TRUNK_INSIDE plus the old wood words), so every trunk hollow
  without rock words is wood. Hollows joined by exits are one trunk; it lies where a member says fallen, toppled, uprooted or
  horizontal, or where two or more are joined by level exits only; else it stands, its up/down members one shaft. A lying trunk's
  axis: through the places of a chain, else a lone room's opposite level exits (or its one level exit), else its fall's line; its
  root is the end opposite the fall named by its own words or a room beside it ("A huge oak has fallen westwards": root east).
- Over the map today: 30 trunk-hollow rooms in 25 trunks; 7 lying trunks (11 rooms), 18 standing; 2 multi-room lying (the
  Mirkwood dark trunk, 3 rooms E-W; the oaken trunk 109118/109119 E-W, root east), 1 shaft of 2 (12495 over 12536). One lying
  trunk has no axis (17173: its one exit is up). 8 of the 30 are shell rooms today (TUNNEL terrain); rooms newly in the shell: 0.
- Blocker for part 2 (shell membership), so this slice stops at the reading plus tests:
  1. Whether a forest or indoor room is drawn by the shell is decided by MasonryRule.drawer()
     (tools/found_gd/rooms/masonry_rule.gd, fact `room.masonry`), recorded in data/overlays/found.json (one designated writer),
     read by bake/cave_shell/masonry.py forms() and rooms.frame_rooms(). The change belongs there, and found.json is rewritten by its
     writer, not a worktree.
  2. The shell only bakes frames from step.wave_frames(): data/cave_shell_waves.json and frames wholly under rock. A forest
     frame with a trunk room in it is not baked by the shell at all.
  3. Above the ground the shell draws its own rim and rock cap (mesh.py) and frame_land lays shell rock where no land is: that
     is an invented outside. A trunk hollow above the ground needs its outside drawn first (a lying trunk's log on the land, a
     standing trunk's room inside its tree model).
- Next: the outside's one owner (the log on the land, the room inside its tree model); then membership at MasonryRule.drawer
  (trunk hollows read through `room.trunk`) and the frames joining the shell's waves; the round tube cross-section along the
  axis; the open shaft through storeys; growth rings and grain along the axis. A lying trunk with no axis (17173) needs a
  rule (its room's longer side, or its neighbour's place).
- Unverified: nothing drawn; no bake. The reading is a word rule: 113982 (a fallen hollow tree seen from outside) and 105144
  (a hideout up a trunk) are not trunk hollows by it; 121459/121460 lie (joined by a level exit only) though the census called
  them standing.

## Audit 2026-12-20

Cleared contradictory `stage: shots` (kept `landed:` history): slice landed, remaining root scope is still open and unimplemented.

## Note 2026-12-21

The user, 2026-12-21: "We have a bunch of logs and trunks rendered - pick them up, rotte, place properly". Slice 2 starts with the outside from existing log and trunk models: a lying trunk is a log model on the land along its axis (root end per the reading), a standing trunk hollow sits inside a trunk/tree model.

## Slice 2, the outside, 2026-12-21

Built (branch feat/657-trunk-outside-1221): fact trunk.outside, owner bake/room_rules/trunk_outside.py:outside, room fact trunk_outside drawn once by the run's middle room (src/runtime/rooms/trunk_outside.gd), hidden while the figure is in any room of it (WallFade.update_trunk). Lying: icons_hollow_oak_trunk_fallen_span (look fallen_trunk, root plate at model -X) along the axis, root end at the reading's root (else the axis direction), as long as its rooms span, never thinner than a 3 m hollow. Standing: FIX.903's trunk pool (mapedits_b_tree_trunk_giant_chamber, single_tree_hollow_old), opening (+Z) to the way out, as tall as its shaft. Rooms of one trunk apart on the map are each their own model; a lying trunk with no axis (17173) has none yet. Needs the package bake. Next: shell membership at MasonryRule.drawer and the round tube sized to the log's body (girth x 3.3 m) and the trunk's inside; until then a kit-walled room's 16 m walls stand through the model from outside. Underground lying trunks (Mirkwood dark trunk, TUNNEL) get their log at their floor, under the land. Reading fixes still open from slice 1: 107264 rejected so 107263 stands alone; 113982 and 105144 missed; 113983 reads standing; 12536 (underground) joined into 12495's shaft. Notes: <storage>/topics/tree-hollows/slice2-outside-notes.md

## Note 2026-12-21

The user, 2026-12-21: queue slice 2 (outside, feat/657-trunk-outside-1221 @ 6e69574bc8) for the next package bake and look at it; the inside slice (shell membership, round tube) follows.

## Note 2026-12-21

Coordinator 12-21 14:15: user asked to land feat/657-trunk-outside-1221 @ 6e69574bc8 for its out-of-tokens session; it goes first into the post-release package bake (v0.3.0 verifier running on 5566998795).

## Map-edit package 2026-12-21

MAPEDIT.891, 121459 Inside a Tree. The user, 2026-12-17: "waiting for the caves-based replacement. not yet done". The check of 2026-12-20 still saw an open enclosure with a gate.

Capture lines: `inside-a-tree:121459:orbit:0:0.7:25`

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
