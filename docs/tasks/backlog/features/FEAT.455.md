---
id: "FEAT.455"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.455 — Troll height in caves: troll rooms stacked under a room above are held to 4.3 m (6858 under 6859)
## Goal and scope

Troll-sized caves (FOLK_SIZE troll; the Fable review of the cave shell, 2026-12-01, W3: "the troll size is lost under any room above"):
a cave room of big folk is held to UNDER_ROOM (4.3 m) where a room of the storey above stands over it (bake/cave_shell/mesh.py
own_height(), heights()). 6858 Lair of the Earth Trolls is 4.30 m against its own 7.4 m. Owned: bake/cave_shell/mesh.py; if option A,
the storey step (Grid.LEVEL_HEIGHT 4.6, bake and client) and every way between the moved storeys.

## Acceptance

- The user's choice between A and leaving it (below); then, for A: troll rooms reach their own height, ground level and the storeys
  above unmoved, every way between moved storeys walked by a check.

## Validation

Rule tests on made-up rooms; for A, stairs_smoke and the way smokes on the baked world, pictures of 6858.

## Decisions and evidence

- The user, 2026-12-02, on the three options (1 cap only under the room above and dome the rest; 2 a taller storey step; 3 move the
  room above): "1. Cap only under the room above, dome the rest (recommended first). Ok, do that in that case".
- Measured by the Caves session, 2026-12-02: option 1 gives nothing. All 46 troll shell rooms with a room on the storey above lie wholly
  under that room's cell (rooms stack on the grid); against the hollow drawn above (39 rooms in the Troll Warrens, Moria, Goblin Town)
  the median troll room is 100 % under it; only 38187 Troll Barracks is free. 6858 sits exactly under 6859 Hidden Burrow. The attempt is
  a local, unpushed commit 0a25ba9af (fix/cave-troll-headroom, mesh.above_limit()).
- 2026-12-02, Fable (user away; <storage>/decisions/fable-2026-12-02-caves.md): the user's option 1 ("Cap only under the room above,
  dome the rest") measured as no change: all 46 stacked troll rooms lie wholly under the room above, only 38187 is free; 6858 sits
  exactly under 6859. Troll height stays as it is (C). Option A (a step about 2 m deeper under storeys holding troll rooms; 6858 to
  7.4 m; about 1 M tokens, one package bake, every way between moved storeys checked) is feature work and waits for the user after
  stabilization. Option B (46 map edits) refused. Open question for the user: A, or leave it.
- For A when taken up (Fable): one rule at the source (the step under a storey follows from the troll rooms it holds, no list of zones or
  rooms), ground level and the storeys above fixed, a check that walks every way between moved storeys.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: none (0a25ba9af local only, not for landing)
Implemented: nothing landed
Validation: the measurement above
Next action: the user's answer, "A, or leave it", after the stabilization phase
Blockers / unverified: the stabilization phase (the user: "100% stabilization only")

## Answer (the user, 2026-12-02)

"Troll headroom - natural solution would be to make storey size depend on the culture. hobbits - small, trolls - huge."
So neither A nor leaving it: a storey's height comes from the culture of the space (hobbits small, trolls huge, others as
today), from one owner (the storey number is the registry row `grid.numbers`, today one constant). Needs a design (which
places take which height, how stacked storeys of different cultures meet) and an ADR when built. Waits behind goal 1's walls
(docs/plan/goals.md, unfinished topics).

## Answer 2026-12-08

The question: Troll height: A (a step about 2 m deeper under storeys holding troll rooms, 6858 to 7.4 m, about 1 M tokens and a package bake), or leave it at 4.3 m under a room above?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> shoud be ok

## Decision (the user, 2026-12-17)

Asked whether the 2026-12-08 answer "shoud be ok" to "A or leave it at 4.3 m" means keeping the fixed storey and closing this ticket,
the user chose "Close, keep 4.3 m". Storeys keep one fixed height; no storey height by culture.
