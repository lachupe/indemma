# Gem study: the Blackened Outpost (orc war camp, Emyn-nu-Fuin)

- Tickets: MAPEDIT.1089 (round 2: "a generated model later"); the model also serves MAPEDIT.1071, 1003, 1012 (census).
- Thing / request: `building:orc-war-camp-gem` (docs/model-requests.md, last row). **Status: made and installed**
  (`icons_orc_war_camp`, 12 x 12 x 5.17 m, 18,681 triangles, kept whole; row `gem.blackened-outpost`, turn 90, the left gap
  plugged). This study is written after the fact, as the reference for the other studies: it records what the model was
  made from and why its numbers stand.
- Importance: **P1** (the user's "perfect example for the special objects"; the first generated gem).
- Map: adra-2026-09-20-9c10a6c6.xml. Cell (590,-70), storey 0. Space `space:blackened-outpost` (found.json, footprint
  [[590,-70]], front `111503 east`).

## 1. The place

**The gem's rooms.** None: an instance front (`away`). The instance (25 rooms) is the Durbuk-hai valley camp: Blackened
Outpost 111710, 111711, 111713, 111714, 111720, 111721; Well-Stocked Armoury 111725, Sleeping Barrack 111726, Dark Burrow
111727, Bloody Butchery 111730, Filthy Pen 111731, Scorched Chamber 111732, Gruesome Cavern 112332, tunnels and caves.

**The rooms around (the ring).**

| Room | Cell | Terrain | Key words |
|---|---|---|---|
| By a Gate in a Narrow Valley 111503 | (589,-70) W | hills | "stumps of oaks ... the remains of a waterfall ... the rocky bed of a dry stream"; its east exit (door) is the gate |
| Burned Valley 111659 | (591,-70) E | hills, sundeath | "Blackened trunks lie strewn across the valley ... charred remains peeking above the ashes"; a small campfire burns here; its west exit (door) |
| Ledge above an Outpost 112378 | (590,-71) N | mountains, sundeath | "A cleft in the rock emerges suddenly onto a large, flat overhang ... Below lies a broad valley, blackened as if ravaged by a raging fire" |
| Bend in the Valley 111502 | (589,-71) | hills | the valley path south-west |
| Burned Valley 111657 | (592,-70) | hills | the burned valley runs on east |
| Constricted Cleft 111654 | (590,-72) | mountains | the cleft behind the ledge |

**Inside, by the ways in.** Blackened Outpost 111721 (behind the west gate): "A natural arch spans a gap between sheer
cliff walls. Skulls, giant skeletons, and other trophies hang from crude nails embedded in the arch. A heavy gate guards
the valley". Blackened Outpost 111710 (behind the east way): "Scorched giant skulls are impaled on blackened poles lining
a cleared path ... a natural bottleneck". Slippery Slope 112379 (below the ledge): "the top of the slope is no more than
fifteen feet away but reaching it is in all likelihood an impossibility": the north way is a drop, one way.

**Terrain, region, culture.** Emyn-nu-Fuin, the Mountains of Mirkwood: steep rock walls, burned oak valleys, ash. Orcs of
the Durbuk-hai (MUME's tribe), elite guards, a super mob in the Scorched Chamber. Sundeath on the valley rooms.

## 2. Legend and lore

- **MUME's words:** a valley burned black and closed by a heavy gate under a natural arch hung with trophies; skulls on
  poles along the cleared path; caves behind for butchery, pens and barracks. Nothing says palisade: the walls are the
  cliffs. The user chose the camp look (a palisade ring with gates) as the outside icon of the whole valley, which reads
  at map scale; that choice stands (2026-11-22).
- **Tolkien, to T.A. 2941:** Emyn-nu-Fuin are the dark mountains of northern Mirkwood, under the Shadow since the
  Necromancer took Dol Guldur (about T.A. 1050). Orcs roam Mirkwood's eaves and passes in his service; the Elves of
  Thranduil keep north and east of them. Nothing after 2941 (the White Council's attack on Dol Guldur falls in 2941 and
  is not mentioned).
- **Built by:** orcs, crude and recent: stakes, hides, trophies. **State:** inhabited and garrisoned (elite guards).
- **Look:** crude, cruel, muted: charred browns, greys, dull black, a little rust. No bright colours, no cartoon spikes.

## 3. Exits and door leaves

From the map's real exits (gem_draft `--space=space:blackened-outpost`). The front faces the main way (gem_spec): the
main way arrives at the W side, so the model's front is its west face in the world.

| Way in | Side (world) | Model wall | Kind, size | Main | Leaf | Flags, door name |
|---|---|---|---|---|---|---|
| 111503 east (By a Gate in a Narrow Valley) | W | front | gate, large | yes | double, timber banded with iron, **shut** | DOOR, no name on the map |
| 111659 west (Burned Valley) | E | back | gate, large | no | double, timber, **shut** | DOOR, no name on the map |
| 112378 north (Ledge above an Outpost) | S | right | gap, large (a drop from the ledge) | no | none | no door; the way back is NO_MATCH (one way) |

- **Solid:** the left wall (the model's: world north). In the made model it is an open gap, closed by the row's `plug`
  (a run of palisade logs, `m1121_gate_palisade`).
- **Hidden / secret:** none.
- **Door names:** the map holds none for the two gates. MUME needs a door's name to open it; the name must be read in the
  game (open question 1). The leaf's look does not depend on it.

## 4. Size and fit

- Bed: one full cell (16 m), away gem, share 1.0, apron 0.5 each side: room for 15 m; no walked side the gem does not own.
- Footprint: 12 x 12 m (told 12). Scale solved 0.98 (inside the 0.7-1.3 band). Door floor: a `large` gate 2.8 m high
  x 0.98 = 2.74 m, over the troll height 2.6.
- Height class: building (palisade 3.5 m, corner posts and banner about 5 m).
- Scale band: 8.4-15.6 m largest side.

## 5. The prompt

The picture prompt as it was given (docs/image-batches/2026-11-22-gems.md, block 001):

```text
A single 3D game asset, one object only, isolated on a plain light grey background, no ground beyond its own base, no shadow on the background, no text, no letters, no labels, seen from above at a three-quarter angle from the front-left corner, the whole object visible with empty space all round it. A small square orc war camp about 12 m a side, standing on a flat level base with no terrain skirt, no grass and no base plate, nothing reaching past its walls. Its ring is a crude palisade of sharpened black-stained logs of uneven height, about 3.5 m tall, lashed with dirty rope and iron bands, a heavier lookout post at each corner. In the middle of the front wall a large double gate of rough planks banded with black iron, shut, as tall as a man and a half again (about 3 m) and 2.6 m wide; in the middle of the back wall a second gate the same, shut; in the middle of the left wall a plain gap the same width with no door. The right wall is solid. Inside: three low tents of black-dyed hides over crossed poles, a fire pit of blackened stones in the middle, a cauldron, a rack of crude weapons, a heap of skulls, a tall pole with a ragged banner, a burned dead tree stump, trampled bare earth. Crude, cruel and ugly orc work of the Third Age, muted charred browns, greys and dull blacks with a little rust, stylised hand-painted look, chunky simple forms, not low-poly, not realistic, no bright colours.
```

Note: the prompt's left/right differ from today's row (the row puts the gap on the right wall, from the north way; the
picture was asked before the third way's side was settled, and the made model has gaps on both sides). The model's four
openings make it usable for any orc camp with up to four ways; a place plugs the ones it does not use.

**Machine spec** (`python3 tools/gem_spec.py spec gem.blackened-outpost`):

```text
The place is 12 m by 12 m (front to back 12 m), standing on a flat level base with no ground skirt and no base plate. A large double gate in the middle of the front wall, 2.6 m wide, shut. A large double gate in the middle of the back wall, 2.6 m wide, shut. The left wall is one unbroken wall with no gate, door, gap or opening of any kind. A plain open gap with no door in the middle of the right wall, 2.6 m wide.
```

```json
{"id": "gem.blackened-outpost", "size": [12.0, 12.0], "height_class": "building",
 "walls": {"left": [],
           "front": [{"kind": "gate", "shut": true, "size": "large", "width": 2.6, "at": null, "exit": "111503 east"}],
           "right": [{"kind": "gap", "shut": false, "size": "large", "width": 2.6, "at": null, "exit": "112378 north"}],
           "back": [{"kind": "gate", "shut": true, "size": "large", "width": 2.6, "at": null, "exit": "111659 west"}]}}
```

**Meshy settings:** image-to-3D, `ai_model: meshy-t2.5`, `topology: smart` (target_polycount set), `texture_model:
meshy-n1`, format `glb`, **target_polycount 20,000**. Why: the first try at 6,000 (the building class goal) lost the
stakes, tents and props of a whole camp; the user kept the 20,000 one (18,681 came back). A 12 m walled compound with
a dozen inner parts is the reference point for the other studies: about 20,000 for a 12 m place of many parts.
Finish smooth at 1024 px (family.json), never decimated or remeshed.

## 6. Open questions

1. The two gates' door names (needed to open them in MUME) are not on the map: read them in the game when someone is
   there (no live test without telling the user).
2. The north way is a one-way drop from the ledge (design Q7): today it meets the right gap at bed level. A ramp or a
   drop from the cliff behind the camp would match the words better; the user decides from pictures.

## 7. Fable review (2026-11-22)

**Verdict: READY (made; the reference, prompt left as it was given)**

Changed:
- Nothing changed. The lesson the other prompts take from it: this prompt said only "The right wall is solid." and gave the left/right ways before the third way's side was settled; the model came back with a gap on both sides. Every other study now uses the strong sentence per solid wall, and no prompt asks for holes, slits or windows on a wall that must be solid.

Open questions answered here:
- Q1 (gate names) is a to-do in the game, not a picture question. Q2 (the drop from the ledge) stays with the user, from pictures of the place (design Q7).

Door names missing on the map are a to-do in the game (tell the user before a live look), not a picture question. See `readings/gem-studies-r1/REVIEW.md` in the knowledge repository.
