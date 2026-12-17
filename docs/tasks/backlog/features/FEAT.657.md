---
id: "FEAT.657"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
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

## Decisions and evidence

- Census 2026-12-17: <storage>/topics/tree-hollows/census-1217.md. About 45 rooms are inside a trunk: about 10 lying, about 20
  standing, about 10 built in or on a tree (house kit). Of 29 checked, 8 are shell rooms today (underground TUNNEL rooms: 106275,
  106924, 106925, 106928, 107236, 105332, 105371, 105637); the other 21 get the mannish kit's walls, a house model or the open sky
  (97154, 17281, 9211, 113269, 553, 110034, 121459 ...).
- The shell already has the form "tree" (round in plan, a high round vault) and wood, bark and web surfaces (FEAT.453 step 7).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: slice 1, the reading (room.trunk: hollow, lying or standing, axis) and making every trunk hollow a shell room
Blockers / unverified: how the shell draws a room above the ground (its outside, the land around it)
