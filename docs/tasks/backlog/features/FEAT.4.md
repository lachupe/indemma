---
id: "FEAT.4"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.4"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "975-1006"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.4 Forlond's own town outside at its North Gate

## Current triage

Forlond outside/side entrances implemented; sea shaping and next-bake acceptance remain.

Evidence: ["TODO.md:975 (live snapshot 2026-10-12)"]

## Decisions (the user, 2026-10-17)

- No Meshy needed: `assets/town/meshy-elven/Grey_Havens_City.glb` is made and already named as Forlond's outside
  `model` in `data/overlays/spaces.json`. Integrate and check what exists (Discovery mode, the editor, the large map's
  icons).
- The coast constraints for the next bake (listed below) belong to the other machine's land bake; until that bake
  the town stands in the sea.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 975–1006

- **FEAT.4 Forlond's own town outside at its North Gate** (F M · U M · I M · C S) *the user, 2026-10-05*: "place farlond
  city icon where it belongs on the map!", then "Agreed add a TODO for the forlond gate". The Grey Havens is one
  instance of both halves (spaces.json patch:mume:10231973: Harlond entered from Harlond East Gate, Forlond's rooms
  added, entered from Before the North Gate of Forlond as a second way in). An instance draws one outside model, its
  town at its footprint by its anchor (Harlond East Gate, 61,-76), so Forlond shows nothing of its own on the map.
  Wanted: one instance able to show a second outside model at another of its entrances (an optional field on the
  space, schema-validated, drawn like the main outside, the instance's rooms and entry unchanged), used for a Forlond
  town outside next to Before the North Gate of Forlond. Check discovery mode, the editor and the large map's icons.
  Built 2026-10-08 (branch havens, tests/havens_block_smoke.gd); findings history in docs/history/todo-done-2026-10.md
  **Needs the next bake, exactly:** the baked sea runs along straight cell lines at the outer sides of the map's
  last land rooms here, east of column x=50 and south of rows y=-75/-76, so their ground squares end in the sea. As
  `coast` constraints in bake.json (as FIX.69(b) did south of Harlond), land rooms with the coast at least a cell
  beyond their outer side: Before the North Gate of Forlond 146 (50,-75), A Dusty Trail 145 (50,-74) and 97017
  (50,-73), Grassy Fields 97016 (50,-72), Vineyard 415 (50,-71) and 416 (50,-70), On a Tricky Path 384 (48,-75), 383
  (47,-75) and 386 (48,-76), Fields 385 (47,-76) and 382 (46,-75); River Delta 359 (49,-76, RAPIDS) as the river's
  mouth; and LAND under Forlond's own town outside the gate (below), the cell south of 146 (50,-76), with the gulf
  south of that. Until then the town's model would stand in the sea.
  The user, 2026-10-08, asked for an elven town model: "Yes, and one for other elven places too" (the models worker
  generates them; the layer names the piece).
  **Built 2026-10-08 (branch havens), seen off screen.** A space's entry takes `outsides`: a list of {room (the room
  outside the way leaves from), side, icon?, model?, evidence?} (OverlaySchema, schema-validated; a `model` is the
  res:// path of a .glb the project has, as the space's own `model`). SpaceEntries.place_side_doors() gives such a way
  in a side door whatever terrain it leads from and into, with the icon and model named (default icon "town");
  LocalSpaceRoot.configure_side_door() draws it in the free cell across the side as the main outside is drawn
  (PortalIcon), no lower than the room it is entered from. The instance's rooms, entry and main outside are unchanged
  (no room moved). The Grey Havens' entry (data/overlays/spaces.json, patch:mume:10231973) has one: a town south of
  Before the North Gate of Forlond (146), in 50,-76, its gate facing the road
  (/home/aza/mume/captures-2026-10-08/havens/FEAT4-146-before.png / -after.png). tests/havens_block_smoke.gd.
  Where the elven models go: Harlond's outside is the space's `model` on patch:mume:10231973; Forlond's is `model`
  inside that entry's `outsides` item. Until the bake fits the coast the town stands in the sea at the gate room's
  level. Unchecked: Discovery mode (a side door is hidden as any, not looked at), the editor's fields (none for
  `outsides`), the large map's icons (a side door has none).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 0679224b7 (2026-10-08) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-10-08: 0679224b7 (old history, came over with the import aed458f614 of 2026-12-01). The board shows it as open work, but the town outside the North Gate is built. Open: an independent review and the named check (tests/entrances_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
