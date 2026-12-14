---
id: "LEGACY-roofs-and-town-edges-from-the-walls-pass-of-2026-10-08"
kind: "mapedit"
status: "done"
priority: "P1"
area: "Decisions waiting for the user"
legacy_id: "LEGACY-roofs-and-town-edges-from-the-walls-pass-of-2026-10-08"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6729-6742"
---

# Roofs and town edges, from the walls pass of 2026-10-08

## Current triage

Only unresolved roof-grouping choices remain; Bree hedge and FIX.75 fading were answered/fixed. See current decisions and FIX.50/FIX.41 before asking for a choice.

Evidence: ["Current decisions: pending choices; FIX.75 completed record"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6729–6742

- **Roofs and town edges, from the walls pass of 2026-10-08** (counts headless; pictures in
  <mume>/captures-2026-10-08/walls/):
  - *Roofed rooms with no roof drawn* [FIX.50, FIX.41]: 221 of the towns' 740 roofed rooms are walled and open on top
    by rule: 118 in buildings of more than eight rooms (the Last Homely House 43, the Black Square's fortress 46,
    Tharbad's guilds 20, Fornost's Long Hallway 9), 103 in houses with no door onto a street (rooms behind rooms, in
    instances). Options: (a) leave them, as a keep is walked through from inside; (b) roof every group whatever its
    size when seen from outside, the roof coming off when the character is in it; (c) roof only the 103 small ones.
  - *The piece on a town's outer edge* [FIX.57]: every side with no way out is closed with the town's own wall kit
    today, which reads as a town wall. You chose "by the town's words": should the towns that name no wall (Hobbiton,
    the villages, Rivendell) get a fence or a low wall there instead, and Bree its hedge? Say which towns to start
    with; nothing was built on a guess.
  - *Lids fading close in* [FIX.75]: below zoom 60 the roofs of the houses round the character fade out, so a cell
    shared by two small rooms shows one half roofed and one open. Keep, or fade only the house the character is in?

## Handoff

### 2026-10-15 the user's answers (session mume-cf)

(roofs, FIX.50/FIX.41) Option b: roof every roofed group whatever its size when seen from outside, the roof coming off when the character is inside it. (lids, FIX.75) Keep the fade close in as it is (option a). Town edges: FIX.57 (in work).

### 2026-10-15 build-mapedits (batch build-mapedits)

Status then: needs-verification. Branch `worktree-agent-a0cd8211bbff406ad`.
- (roofs, option b) Built as a rule in tools/found_gd/rooms/map_buildings.gd key_of(): every roofed group has its lid whatever its
  size (`house_max_rooms` no longer caps a lid; it still caps a house for the space rules) and whether or not it has a
  way of its own under the open sky; MapWindow.update_roofs() already takes the lid of the group the character is in
  off. Two exemptions, so that no lid lies in rock (a cave never qualifies): under_rock(): the roofed rooms joined to
  the group by exits, across frames, lead out to rock and never under the open sky (a house off a dwarven hall,
  catacombs: they stay open on top, as before); sunk(): a room of the group is itself under rock by its structural
  sky and no layer states it a cellar (the Checkpoint and Passages of the Black Square's gates, 102824, 102825,
  102835; a cluster of cocoons in the webs, 109236). And a room up a tree is no room of a building reached from one
  (its tree grew through the new lid of the web tunnels at 106307). An adviser (Opus) was consulted on the rule; the
  flood across frames is his.
- Headless on adra.xml, shipped layers (tests/buildings_smoke.gd): 921 buildings holding 1,641 rooms (the largest 35);
  every lid clears what stands under it in the 154 sampled. Lidless roofed groups left: 240 rooms, all in rock or
  with a room under rock, and the Abandoned Cellar (6894, the smoke's untested room).
- (lids, FIX.75) Kept as they are, by the answer: nothing changed.
- Not touched: FIX.50's record and data/overlays/spaces.json (claimed by mume-da/night-havens2); this is code only, so
  it needs neither. FIX.41 (Fornost) gets its keep's lid from this rule: see its handoff.
- Pictures (off-screen, xvfb, Forward+, shipped layers, noon; <mume>/captures-2026-10-15/build/): ROOFS-8050-lhh-outside-{before,after}
  (the Last Homely House roofed from outside), ROOFS-8057-lhh-inside-{before,after} (inside the Dining Hall: no roof
  over the group, the stair room beyond, another group, roofed), ROOFS-3998-fornost-outside-{before,after} (Fornost's
  keep roofed), ROOFS-102795-blacksquare-outside-{before,after} (one roof over the Black Square's compound; the rock
  inside it stands through the roof's hole: looks odd, for the user's eye).
- Possible follow-up (not measured): src/runtime/rooms/room_sides.gd raise_walls() lifts every wall of a building's storey to
  its highest room's ceiling; in a big group one tall hall now lifts every corridor's walls on its storey. Not seen in
  the pictures; the adviser suggests raising only the outer sides for groups over 8 if it shows.
- Undo: revert tools/found_gd/rooms/map_buildings.gd and tests/buildings_smoke.gd.
- Look at: the four views above, and any keep you know from outside and inside.
- found.json: no refresh needed (no layer changed).

### 2026-10-15 the user's answer on the Black Square, and build2

The user (2026-10-15, through the coordinator, item 19): the Black Square (102795 and its group) stays OPEN on top,
like the rock halls, not one huge roof with the rock mound through it; a rule if a sensible one covers it.
Built on branch `build2` as a rule, MapBuildings.streets() (tools/found_gd/rooms/map_buildings.gd): a group past
`house_max_rooms` (8) most of whose rooms are open ways (open_way(): ROAD terrain, or a name such as road, square,
street) is a walled town's streets and has no lid. The sky rule reads such streets roofed where MUME gives no sun
(CITY, NO_SUNDEATH). Map-wide this rule takes the lid off one group only, the guard keep of Angmar's square and Dark
Roads (102796, 17 of its 21 rooms are ways; the Ghastly House 102798 in it goes open with them). Small covered ways
keep their lids (Trader's Way 81, the Curving Bridge 105229, the Inlaid Stone Walkway 85, Under the Causeway 95760).
tests/buildings_smoke.gd: a synthetic row of nine roads read roofed has no lid; on the map 102796 and 102816 have none.
Pictures: BLACKSQUARE-102795-outside-{before,after} (before: one roof over the compound with the rock through it;
after: open on top, the square, the roads and the rock as before the lids came at every size). Status stays
needs-verification. Undo: drop streets() from key_of().

### 2026-10-15 the user's look (session mume-cf)

The Last Homely House roofed from outside (8050): "nice". The Black Square stays open (in work). Rivendell's layout round it ("a total mess. Arrows, jumps, strange layouts all over the place") is its own ticket.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
