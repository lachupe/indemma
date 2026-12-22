---
id: "FEAT.353"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.353 — Ancient Broken Road caves: study, new layout, then the cave look
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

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

Type: research, then layout, then build
Area: caves / instances
Depends on: FEAT.212 (the cave shell, for the last step). Child of FEAT.302.
Owner: unassigned

## Goal and scope

The caves along the Ancient Broken Road (ABR) are held out of the cave shell rollout (FEAT.212). The user, 2026-11-23: "There are caves on ABR,
caves I in general have no knowledge about and the layout was not looked at. I guess it is worth to put them aside first and do a study, new
layout, then caves". Nobody has checked that their layout fits what their rooms say, and a new cave look over a wrong layout would only polish it.

In this order, each step shown to the user before the next:

1. **Settle the list.** The table below is a rough cut. Decide from the map and the texts which caves belong to the road.
2. **Study.** Read every room text of each cave across rooms, with its exits and how it joins the road: what the place is, who lives there, how
   its levels stack, which ways are hidden, what is a natural cave and what was built.
3. **Plans of today.** A floor plan of each cave as laid out now, marking what contradicts its texts.
4. **New layout.** A proposed layout where it clearly helps, explained in game terms, for the user's yes. Exits decide what joins; no exit is lost.
5. **The cave look.** Only then the shell, formations, secrets and rock colours of FEAT.212, as their own rollout wave with the user's yes on its room list.

## Acceptance

- The user has agreed which caves belong to the road.
- Each has a written study and a plan of today's layout; the user has seen them.
- Each layout change was agreed by the user, and every exit of the map still walks.
- No cave of the final list gets the cave shell before its layout is settled.
- Each cave is judged on whole-room pictures, from the map camera and at eye level.

## Validation

Steps 1 to 3 are read-only, so the user's look is their check. Layout changes: `tools/preview_bake.sh` with captures until right, then `tools/quick_gate.sh` once. The cave wave lands through the Coordinator.

## Decisions and evidence

- ABR is the Ancient Broken Road (the user, 2026-11-23). FEAT.302 lists "the troll caves (ABR)". The Troll Caves are 10 walking steps from the road, so they are on the hold list. The Troll Warrens are also 10 steps away, but FEAT.302 names them as a zone of their own: step 1 decides.
- How the first list was made: every cave whose entrance is within 8 walking steps of a room named for the road, plus the cave named for the road and the Troll Caves. 36 caves, 390 rooms.

| Cave | Rooms | Built rooms | Steps from the road |
|---|---|---|---|
| `space:the-troll-caves` | 199 | 77 | 10 |
| `space:the-ancient-broken-road-2` | 62 | 1 | 5 |
| `space:dark-cavern` | 21 | 2 | 1 |
| `space:path-to-the-bandit-camp` | 20 | 20 | 1 |
| `space:abandoned-mine-workings` | 14 | 0 | 4 |
| `space:down-a-wet-tunnel` | 9 | 1 | 3 |
| `space:barracks` | 7 | 2 | 2 |
| `space:small-cavern-canyon` | 5 | 1 | 5 |
| `space:smelly-cavern` | 5 | 0 | 3 |
| `space:a-hillside-cave-2` | 4 | 0 | 5 |
| `space:in-a-natural-cave` | 4 | 0 | 8 |
| `space:wide-cave-entrance` | 4 | 0 | 1 |
| `space:a-small-earth-chamber` | 3 | 1 | 6 |
| `space:roughly-cut-cave` | 3 | 2 | 6 |
| `space:smelly-cave-4` | 3 | 0 | 8 |
| `space:an-underground-beach` | 2 | 0 | 7 |
| `space:dark-cave-4` | 2 | 0 | 6 |
| `space:dry-cave-3` | 2 | 0 | 3 |
| `space:mossy-cavern` | 2 | 0 | 7 |
| `space:narrow-tunnel` | 2 | 0 | 3 |
| `space:watery-brown-cave` | 2 | 0 | 5 |
| `space:a-small-dark-cavern` | 1 | 0 | 5 |
| `space:animal-burrow` | 1 | 0 | 7 |
| `space:beehive` | 1 | 0 | 8 |
| `space:cavern-in-the-grey-mountains` | 1 | 0 | 3 |
| `space:dark-cave-6` | 1 | 0 | 3 |
| `space:dark-den` | 1 | 0 | 3 |
| `space:dark-musty-lair` | 1 | 0 | 8 |
| `space:dusty-inlet` | 1 | 0 | 6 |
| `space:hidden-pit` | 1 | 0 | 5 |
| `space:stale-pit` | 1 | 0 | 4 |
| `space:trollhome` | 1 | 0 | 7 |
| `space:valley-cave` | 1 | 0 | 5 |
| `space:web-draped-grotto` | 1 | 0 | 3 |
| `space:wolf-lair` | 1 | 0 | 4 |
| `space:wolf-lair-2` | 1 | 0 | 2 |

## Handoff / resume

Updated: 2026-11-23 CET
Commit: none (ticket only)
Implemented: nothing; these caves are left out of the cave shell's wave list on branch poc/cave-wave-1's working files
Validation: none
Next action: step 1, settle the list of caves with the user
Blockers / unverified: the list is by walking distance only, and may hold caves that are not the road's or miss some further off


### Study and decisions, 2026-11-25 (the user away; the user via the Coordinator: "Do whatever you want with the caves"; ADR 0095)
- Census (storage tmp/abr/census.json): 36 places, 390 rooms. No room stretched, no two rooms on one cell; one exit drawn the wrong way
  (118688 north to the Hovel 119357, laid south-west: its north cell holds 118708) and one long way (118929 to 118930, 3 cells).
- Reading: every room's text, place by place, through the Batches API on credit (claude-sonnet-5-5, about $0.16; prompt
  mume3d-knowledge prompts/abr-caves-study-2026-11-25.md; answers tmp/abr/study.json). 34 of 35 layouts "keep"; its one
  "relayout" (Down a Wet Tunnel) was the reader's misreading of the grid's north, and its exits agree with the grid.
- What they are: the Troll Caves (a deep complex: goblins hold the middle levels, trolls their homes and hoard, a ruined dwarven tomb
  hall to the east, bats and underground streams); the road's own cave (a carved walkway used as an orc guard post over natural caves
  with a troll lair and spiders); a ruined roadside inn over tunnels (Dark Cavern); an abandoned sandstone mine; a cottage over a
  muddy tunnel; orc barracks; and some twenty one- to five-room dens, lairs and grottoes. The bandit camp's path is open land.
- Decided: keep every layout (the user: "Most of the time instance design makes sense"); wave 5 of the shell = the 35 caves.
- Decided: grow only rooms whose words say vast, to 2 x 2, neighbours keeping their size (tools/cavern_space.py --keep-sizes:
  a way pulled apart is a tunnel the shell carves, never a stretched room): 118907 Luminous Cave, 118889 Expansive Cavern,
  118902 Lofty Cavern (the Troll Caves), 118326 Abandoned Mine Workings. Not grown: 119110 Cavernous Maw (the entrance),
  119186 Stone Hall (built, dwarven; FEAT.268's colossus).
- Decided (the user, 2026-11-25: "orc wall kit - that's also caves, isn't it?"): an orc kit or a kit cut into the rock is the shell's
  (rooms.carved_finish(): rough, finished for the dwarves' cut rock); masonry, timber and houses keep their kit. Reaches every wave.
- Decided after the first look (tmp/abr/after2): Moria's Dingy Passage 37487 became a lone patch of rock between dwarven halls. Orcs
  in another people's halls keep the halls: an orc-kit pocket of at most four rooms joined to built rooms and to no cave room stays
  built (rooms.hold_with_the_hall(); 9 Moria rooms, no ABR or Goblin-town room).
- Left as noted: two slopes drawn level (15932, 16178), two ways down landing a few cells off (118674 to 119328), the Hovel's way.
