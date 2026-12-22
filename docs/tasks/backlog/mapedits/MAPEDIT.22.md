---
id: "MAPEDIT.22"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.22"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "344-356"
closed: "2026-10-25"
---

# MAPEDIT.22 Durin's Chimney: the vast chasm, and the tower out in it

## Current triage

Durins Chimney layout/exteriors redesign outstanding; shaft/tower decisions required before applying.

Evidence: ["TODO.md:344 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 344–356

- **MAPEDIT.22 Durin's Chimney: the vast chasm, and the tower out in it** *the user, 2026-10-09: "The durins chimney
  shouldn't look like this i guess. Also the issue is that the chimney apparently goes up in a wast chasm, right? So we
  likely need to rework the layout and exteriors of the room to show the wast chasm and then somewhere there on every
  level should be the chimney going up. May be it should look exactly like right now, but be more distant from the
  rooms, out there in the chasm."* Today (landed 05505397) the tower is seven sections, one a level, stood by hand in
  each level's room (data/overlays/readings.json `hand` chimney_tower), at the bridge's middle or beside it, inside the
  room's own frame. Wanted: the Chimney's rooms laid out and dressed as ledges, bridges and galleries round one vast
  open shaft (open sides, the depth below, the dark above), and the tower standing once in the shaft's middle, away
  from the rooms, seen from every level. Rework of layout and exteriors (docs/durins-chimney-and-tower.md has the
  levels and the rooms' words); likely a FEAT.

  - Open questions: the shaft built in code (open sides over a void, the levels as ledges) or a generated model of the
    chasm's walls; and whether the seven sections become one tower standing once in the shaft.

## Handoff

### 2026-10-15 the user's answers (session mume-cf)

(6) The shaft built in code (open sides over a void, the levels as ledges); schematic is fine for now, to improve later. (5) Asked again with the rooms named: whether the 18 Chimney rooms (docs/durins-chimney-and-tower.md table) are laid round one open shaft with the tower standing once in its middle.

### 2026-10-15 chimney-stair (batch chimney-stair: MAPEDIT.22 with MAPEDIT.17)

State: needs-verification (the user's look). Branch `chimney-stair` (worktree .claude/worktrees/agent-a668b20e757e135f5).
Design checked with an adviser (opus) before building; its cut is the one built (no ghost decks of the other levels,
walls only under the level, one hook into the surround).

- **Built, in code (schematic, as answered).** The rooms keep Pandora's positions and storeys (data/overlays/pandora.json,
  untouched; the user's rule: Pandora's layout and heights). Pandora stands the seven groups in a band a few cells
  wide on nine storeys with Moria's other rooms crowded round them on every storey, so no straight column of the frame
  is free on every level; and the window draws one storey of an instance at a time. So the shaft is drawn for the
  storey the body is on: `src/runtime/map/chimney_levels.gd` (ChimneyLevels: the levels, each level's middle from a room of it
  by its words, the pocket = the storey's free cells within 2.4 cells of the middle, the holes) and
  `src/runtime/world/chimney_shaft.gd` (ChimneyShaft, a MapWindow child like the place cover): the tower ONCE at the
  storey's middle (the model's sections, Durins_Chimney_Tower.glb, stood from the dark bottom to 64 over the level,
  joins at fixed heights of the frame, darker away from the level); the walls of the pocket and the spans hung from
  under the floors 30 down into black (a rock lip where rock meets the void, the face falling from a ledge's lip
  where a room stands across; outline resampled, pushed by noise, smoothed: never a cell's edge), a black bottom out
  of the fog. The surround cuts the pocket (`InstanceSurround.gather_end()` adds ChimneyLevels.holes_for(); a hole's
  new `void` draws nothing over it, `Field.in_void()`); the light is the void's on those storeys (MapLighting.enter():
  over_void). MaterialLibrary gained the NO_FOG flag.
- **The levels' middles** (cells of Moria's frame): east road (116.5,-205.6) with the stub's pocket on the same storey
  (-8; the stub 37835 stands on -8 in the layout, Pandora's -5 with its elevation) at (119.6,-221), no tower there;
  Hwain's Way (118.5,-209.3); Durin's Way (118.5,-208.3); Mahal's Way (116.5,-206.2), past the bridge's east end; the
  planks, the remnant and the arch (116.5,-207.0), in the bridge as the words say; Azaghal's Way (115.5,-208.6), out of
  reach.
- **Data (data/overlays/readings.json).** The seven hand `chimney_tower` props are gone (37894, 34315, 37960, 37771,
  37452, 37521, 37216; each note says why). Hwain's Way's bridge (37894, 37896) and Azaghal's Way's (37217) are spans
  (`add: bridge:stone@east`) by their words, so they draw as decks with open sides. data/props/rules.json's
  `chimney_tower` kind is left (props rules not touched); nothing stands it now.
- **Checks.** tests/chimney_shaft_smoke.gd (new, map tier): the rooms' storeys, the stair's column, every compass exit
  among them meets, each level's middle clear of other rooms, its pocket free, the holes = the pocket, no hand tower
  left, drawn on 37771/37216/37958: shown, ONE tower from under the bottom to 50+ over the floor, slender, no room
  prop, nothing of the rock over the pocket; hidden at 38942. tests/meshy_looks_smoke.gd: the seven rooms stand no
  tower. tests/golden/props_rooms.json accepted (its own commit). Gate: see the commit / the coordinator's report.
- **Pictures** (off-screen, xvfb, Forward+, shipped layers, noon): /home/aza/mume/captures-2026-10-15/chimney/ —
  `before/` and `after/` by view, `sheet-before.png`, `sheet-after-a.png`, `sheet-after-c.png`. Telling:
  `after/37771-eyes-tower.png` (first person on the arch, the tower splitting the bridge), `after/37521-wide.png`,
  `after/34315-play.png`. visual-checks.md J4.
- **Undo.** Delete src/runtime/map/chimney_levels.gd, src/runtime/world/chimney_shaft.gd (and .uid), the "Durin's Chimney hook" lines in
  src/runtime/world/map_window.gd, the two lines in InstanceSurround.gather_end() and the `void`/in_void() lines in its Field,
  the ChimneyLevels clause in MapLighting.enter(); readings.json: put back the seven `hand` lines (git show
  origin/main:data/overlays/readings.json) and drop the three `add` spans; re-accept the props golden.
- **Open.** found.json: a refresh is likely wanted (readings.json's spans change the rooms' props); the designated
  writer's. Compatibility not looked at (no shader changed; one material flag). The lips of rock round the void read
  as dark rounded shapes from the play camera; the pocket is narrow where Moria crowds it (Durin's Way: 6 cells); the
  other levels' bridges are not drawn (a lattice of stubs on the walls would be the next step); the tower's sections
  far from the level are a plain dark stone, not the model's texture.

- 2026-10-25: closed on the user's look at 37217 Durin's Chimney: "I think mapedit 22 nails the looks on endless stairs and
  durins chimney for me"; "It should be distant and the stair is around it". Its column with the stair winding round it is
  the reference for the Endless Stair (MAPEDIT.17).

### 2026-10-25 (branch `mapedit/endless-stair`, recorded in MAPEDIT.17)

The user approved this look as the reference at 37217: "I think mapedit 22 nails the looks on endless stairs and durins
chimney for me"; "It should be distant and the stair is around it". Changed on the branch: the tower stands at ONE point
on every level (it had a point a level, the "present like 5 times" at 38933); round 2 adds matte stone and the shaft's
cliffs with layers above and below (ChimneyDepths) and a warm light below. Details, pictures and undo in MAPEDIT.17.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.153: the Endless Stair and the Chimney are re-derived
