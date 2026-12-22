---
id: "FEAT.17"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.17"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1185-1197"
closed: "2026-11-02"
---

# FEAT.17 Murals: carvings, paintings and scrawls on the walls where the text names them

## Current triage

Text-described murals feature outstanding; presentation priority secondary to geometry.

Evidence: ["TODO.md:1185 (live snapshot 2026-10-12)"]

## The user, 2026-10-17

- "feat 17 do, but also grep descriptons for mural. some are on the walls". Counted 2026-10-17 over adra.xml (descriptions
  and room contents): 954 rooms name a carving, painting, runes, relief, mosaic, scrawl, mural, fresco or tapestry; 360
  of them put a carving, painting, runes, relief, mosaic or scrawl on a wall, pillar, ceiling or door in the same
  sentence (by area and words, roughly: dwarven 129, elven 70, orcish/evil 41, Men of Arnor 20, other 100; 36 defaced);
  41 say mural or fresco outright; 96 name tapestries (cloth, a hanging, not a mural: kept apart). Several name the wall
  ("on the north wall", "the murals of the eastern wall", "both the north and south walls"), some a ceiling or dome
  (104208, 119843, 113536) and a few the floor (mosaics: 34438, 17532), which are not walls. The list, with quotes:
  /home/db/mume/storage/feat17-murals-2026-10-17/SUMMARY.md (rooms.json beside it). The maker by area is rough
  (word matches): read the room before choosing a piece.
- Pieces need credits (none this month): design and placement first, pieces next month.
- Study 2026-10-17 (the user: "study, find the most prominent and handle them separately; build a few variants for the
  elven, men, dwarven, orcish, troll places, at least 3 variants each; study BBT, the evil priest, the sage room; smob
  places might have special room covers"; a budget of 400 Meshy credits; "check existing imagery, make pictures with
  meshy"). Classification of 368 candidate rooms: /home/db/mume/storage/feat17-murals-2026-10-17/classified.md
  (generic 146, lore fit about 102, richly described about 86; 48 hung paintings and 40 false hits left out).
  Existing art: the dwarven knotwork band, the orcish Red Eye wall, the defiled frieze and chains are installed but
  chosen by seed, not by words; two elven carved-panel pictures (ChatGPT) in storage/openai-elven/walls; the Moria
  plan's aule-relief and victorious-king-relief prompts were never made. BBT: the Dreadful Cave (116313, 100838,
  6919: soot, charcoal marks, crude carvings, dried blood) shapes the troll set. The sage (Redhorn Pass 15298, 15303):
  smoothed red Caradhras rock, a golden rune plaque; no mural.
- Proposed (363 credits, not yet confirmed; a trial of 3 pictures, 18 credits, first): 15 generic flat pictures (3 a
  culture, nano-banana-2, 90); 13 pictures for the prominent rooms (gpt-image-2, 117); 7 relief pictures (42) with
  relief maps computed from them (free), the elven ChatGPT panel as the eighth; 3 lair covers (Celepharn, Muranog's
  tapestry ceiling, the Graven Throne's arches, 18); the sage's rune plaque (6); 3 hero relief models to compare
  with the relief maps (Meshy latest, 90). Drawing: a `mural` kind hung on the wall the words name (as FIX.119's
  banners), the picture chosen by culture and kind, defaced in the shader; the prominent rooms by hand entries.
- Pictures made 2026-10-17 (the user's yes per step; 270 credits): two trial rounds (36; the first came back as
  transparent cut-outs: img.py always removed the background, now `--keep-background`), then 34 pictures (234):
  13 generic tiles (elven Noldor frieze, Lorien and Mirkwood forests; Arnor battle and kings, Dunland cave painting;
  dwarven mosaic and host; orc soot scrawls and a defaced dwarven relief; troll soot rock, gouged figures, crude
  murals) beside the trial's forge relief, sea fresco and Red Eye; 10 for prominent rooms (Osse 1773, the sky dome
  13371, the Mirdain court 13355, Aule weeping 37460, the Vault of Glory dome 37451, Weathertop 5122, the burial
  mound 17279, the Hall of Flame 96670, Nagrorh's dome 2085, Durin's stars 37765); 7 reliefs (dwarf king 37979, Aule
  and the Fathers 37460/37527, a rune band, mellyrn 13371, early Men 5120, Fornost citadel 79993, an elven leaf-arch
  frieze); the lair covers (Celepharn 80001, Muranog's hangings 37989, the Graven Throne 96694) and the sage's plaque
  15298. All in the picture library under <culture>/murals/; sheet and log in
  /home/db/mume/storage/feat17-murals-2026-10-17/ (batch-sheet.png, batch.log); briefs checked against the rooms,
  Tolkien and MUME lore (BRIEFS-checked.md). Three framed pictures cropped locally (textures/). Known flaws: the
  sage's plaque border is real Norse runes (readable); the troll gouged figures look like gingerbread men; dwarven
  borders lean to Celtic interlace.
- The user's answers on the briefs: the Red Eye in all orc places; legend homes dropped (Arvedui's Memoir Chamber,
  the Halls of Doom/Vestige of Numenor, Shrine of Aule, Temple of Seven Fathers, Memorial Shrine, Flowery Terrace,
  Rock-covered Corridor, Dwarven Training Home, Home of a Pony Breeder, Ankor's Bower); Weathertop's tomb and frieze
  as the old Men of Eriador; both elven forests, by place.
- Hero relief models (the user's yes, 90 credits): the dwarf king (37979 north wall), Aule and the Fathers (37460
  ceiling, 37527 east wall), the mellyrn (13371); every other relief gets a relief map computed from its picture.
- Hero models made (90 credits; 360 of the 400 spent): storage/meshy/feat17-aule-fathers-relief (a good shallow
  relief panel, 4,882 triangles, 0.14 deep against 1.9 wide), feat17-mellyrn-relief (a panel of five gold-leaved
  trees, 0.04 deep; the trees may be cut through: check for thin openwork before fitting), feat17-king-relief (Meshy
  made a free-standing statue of a crowned dwarf with an axe on a base, not a relief: usable as a statue, not as
  the 37979 wall relief, which takes the relief map of its picture). Previews: storage/feat17-murals-2026-10-17/{a,m,k}.png.
- The user, on the king: "keep the statue and also create a relief". The relief retried on Meshy T2 (15 credits;
  375 of the 400 spent, 25 left, spending stopped): T2 too made a statue group (the crowned king, axe raised, a
  foot on a fallen orc; storage/meshy/feat17-king-relief-t2, 5,450 triangles, preview k2.png): Meshy's image-to-3D
  cuts the figures out of a carved panel. Both statues kept for the `statue` kind. The 37979 wall relief: the T2
  statue pressed flat in code (depth scaled to about a sixth) and set against a granite panel, a high relief at no
  cost; the relief map of the picture is the fallback.
- Next: install the pictures as textures, the `mural` kind and its wall choice, the hand entries for the prominent
  rooms, the relief maps; the installed orcish/defiled kit walls chosen by words instead of by seed.
- Second search (the user, 2026-10-17, room 9634 "a coarsely-depicted but vivid battle picture"; "rerun the search over
  the map for similar words: picture, painting, bas-relief"): 9634 was missed by the study's words (no "picture", and
  its inscription names no wall) and by mural-desc, which had no picture/painting-of-scenes words. The rule now takes
  wall pictures, a battle picture, paintings of battles/scenes/victories, mosaics showing/of, pictographs and a few exact
  phrases (29 new rooms, 2 of them at the 6-prop cap); the clear rooms its words miss by hand (25). 52 more rooms draw a mural (9634 as
  `men_battle`, a new look on the Arnor battle picture; heraldry 80007 as `men_kings`), and 13400 Hall of Celebration
  changes from the Men's own look to elven; existing pictures only, no credits. Hung paintings in homes stay with the
  `wall_painting` kind. List with quotes and cultures, the doubtful and the false hits:
  /home/db/mume/storage/feat17-murals-2026-10-17/second-search.md.
- Murals' places and look (the user's screenshots, 2026-10-17: Osse's Temple 1773 "there is one, though it is a bit
  strange and strangely brought on the wall. covers the window", a dark square tile with a small brown square beside
  it; 13354 the panel half behind a column while a small framed painting held the free wall, and the words put that
  mural on the domed ceiling; "Check all props in rooms where murals landed, they likely need to be replaced and need to
  take proper, prominent place"). Causes, from the real rooms built headless: the wall slot was the generic one (fixed
  inset 0.75/1.5 m: in 1773 the panel stood 0.21 m inside the elven house's wall, showing through its window; in rock
  rooms 0.7 m in front of the wall), blind to the kit's window pieces and to the columns; the panel was drawn through
  the room's palette (tinted and muted with the walls: dark); the small square was the `wall_painting` kind (a reading
  in 1773, rule wall-painting-desc on "painted mural" in 13354). Decisions (MapProps.fresco_slot(), lay_fresco(),
  settle_wall_art()):
  - The mural is placed last and takes plain wall only (not a window, a doorway, a gate, a corner; a kit's detail
    piece, a niche or buttress, only where no plain wall takes it), on the wall's measured face, seen from the middle
    of the room past columns and statues; best the side the words name, then the side facing the way in, a closed
    side, the middle of the side, nothing standing against the wall under it.
  - A fresco: 3.6 x 2.4 m (2.6 m wide where no plain stretch takes 3.6), foot 0.6 m, top under the ceiling, the middle
    band of the square picture, lit by the room, the picture's own colours (no palette), flat on the plaster.
  - No `wall_painting` (framed painting) in a room that draws a mural, unless a hand placed it.
  - Where the words put the art only on a ceiling or dome and no hand put it on a wall, it is drawn on the ceiling
    (the room's mural picture over the vault, RoomCeiling.ceiling_art()), not on a wall: 13354 and 104208 A Domed Chamber ("The ceiling is a great dome, decorated with frescoes").
  - Checker tools/murals/check_places.gd builds every mural room as the game does and reports windows, hidden, framed
    paintings, off the wall, missing. Over adra.xml: 260 rooms, 236 on a wall, 2 on the ceiling, 22 with no wall
    (street, field, water: not drawn, as before); window 0, framed painting 0, off the wall 0, missing 0, hidden 2
    (38087 Bend in the Narrow Passage, 38244 Great Hall of the Durghash: every place on their walls is behind
    something). Report: /home/db/mume/storage/feat17-murals-2026-10-17/places-check.tsv. murals_smoke builds 1773,
    13355, 9634 and 13354 and checks each.
  - Not done: a fresco on more than one wall (one mural a room as before); not looked at in the game.
  - Open questions (second search; not added until answered):
    - Goblin-town's 77971 Well of the Ancients ("Murals unseen by anyone for ages", draws elven) and 104893 Hall of
      Murals ("Painted images ... defaced by the orcs", draws orcish): already murals; whose art? Recommended: defaced
      dwarven for both.
    - 116335 An Old Grave Chamber (the Ancient Broken Road, a great warrior's violent scenes) and Dunland's 60228/60232
      (torture mosaics; Ungoliant at Laurelin): Men, Dunlending, or leave out? Recommended: Men for 116335, leave 60228/60232.
    - A Northmen picture for 9634 (it shows the Arnor battle for now): fine, or make one next month?
    - Ceilings and floors the search found (7919, 37243, 97482, 113505; floors 3914 Ulmo, 79978, 112620): add painted
      ceilings to data/props/murals.json? Floors have no drawing yet.

## Review by the words (the user, 2026-10-17, branch claude/feat17-murals-by-words)

- The user, of 13353 An Ornate Archway ("Large murals cover the north and south walls" drawn as one 3.6 x 2.4 m tile
  on the east door wall; the bench the words push against the east wall stood at south): "I am not sure why you invent
  and apply the 3.6 x 2.4 cap ... go over all rooms, where murals / pictures etc are assigned and check according to
  the room description: placement, size, type, culture etc; if description says full wall and there are windows or
  props in the way - remove or move them ... Murals and pictures have higher value then default props."
- Done: all 434 rooms with a mural, framed painting or carved relief exported with their words, walls and props
  (tools/murals/export_rooms.gd) and read room by room (8 readers, guide and results in
  /home/db/mume/storage/feat17-murals-by-words/: GUIDE.md, results.jsonl, apply-log.txt). Each room's reading is
  data/props/murals.json `walls` (432 rooms; 64 `none`: tapestries, carved doors, art in another room): its pieces
  (medium, sides the words name, cover, height, culture, picture or a wish), the props the words did not mean
  (`props_off`) and those moved off the art or to the side the words give (`props_to`).
- Drawing (MapProps.read_wall_art(), place_wall_art()): the art of a reading stands before every other prop, on each
  side named (`all` every walled side), sized by the wall itself: whole_wall/band every plain run end to end, large
  three quarters of the longest run, panel a third of the wall, small a metre; floor_to_ceiling up under the wall's top
  (13353: 15.6 m wide, 0.25 to 6.0 m on both walls), a frieze under the top, eye level to two thirds of the wall. The
  picture repeats along its length at its own shape. Windows of a wall the art covers are walled up; seeded accents
  within 2 m of the art go; the ground in front of it is kept (corners free). No fixed size cap.
- Props: removals the readers proposed were kept only where the prop's own evidence is the room's words or a reading
  (a misread: columns of glyphs, chandeliers in "columns", chests in a carving) or a duplicate; props the room's name
  or flags give (a temple's altar, a bedroom's chest) stay and stand clear of the art; tapestries stay banners (FIX.119).
- Checks: tools/murals/check_places.gd reads each room against its reading: 260 mural rooms, 0 faults (window, missing,
  unread, side not drawn); murals_smoke 562 checks with 13353 built; quick gate PASSED.
- Not done / open: ~130 pieces have no fitting picture (`wish` in the reading; drawn with their culture's look for
  now) - candidates for the next picture batch; art on pillars, open-sided rooms and sides the map draws with no wall
  (37420, 113510, 13365, 5128, 34438, 97217) fall back to the best wall; seeded-accent clearing not exercised by the
  tools (no seeding there); not looked at in the game. props_golden_smoke was already red on main from FEAT.17's
  mural items (189 rooms), not from this change.
- Landing fix (Coordinator, props_smoke on 86 The Marble Staircase): a reading's art with no wall to carry it was
  dropped silently; it is now listed as not placed like every other wall thing (MapProps.place_wall_art()), and the 86
  check also refuses a `mural` there (its runes and carvings are the reading's two pieces). props_golden_smoke: the
  same failure and dump sha256 (b7f2e21c...) on origin/main 8f024d281 and on this branch: nothing of this branch's.
- In-game fix (the user, 2026-10-18: "5280 has no carvings?"; off-screen captures at the user's request,
  /home/db/mume/storage/feat17-murals-by-words/capture-5280/): the game lays 5280 over more than a cell, its wall
  pieces a segment a holder (RoomSides.build_segments()) and the room drawn at 0.44 of a cell with 1.8 m walls. The
  wall measure looked one level down only (no wall: art not placed) and the art's heights were metres (over the
  wall's top). Now every piece under a side is measured, heights are shares of the wall, and the picture's repeats
  count the room's drawn width. Checked in the game's own build (world_capture on the GPU, off screen): 5280 four
  walls at eye level, 13353 the fresco wall to wall. The tools' standalone builds do not lay rooms out over several
  cells, so murals_smoke does not cover that case.
- Rule kept as feedback: murals take walls, size, medium and culture from the room's words; no size caps; they
  outrank ordinary props.

## Where to see them (for the user's walk, whenever; 2026-10-17)

Each line is a room to `mgoto`; what it should show. Since 2026-10-17's second search the wall art is a wide fresco on plain wall facing the way in (see above); 13354 Inside a Circular Antechamber has its mural on the domed ceiling.

Prominent rooms (by hand):

- `mgoto 1773` Osse's Temple (the Grey Havens): Osse's frescoes: gentle ripples, storm swells behind
- `mgoto 13355` Court of the Mirdain (Ost-in-Edhil): engraved panels: two Trees, a smith with a jewel, the ice crossing, a hall
- `mgoto 13371` Stately Concourse (Ost-in-Edhil): 3D relief: gold-leaved mellyrn (Meshy model)
- `mgoto 37460` Vault of the Maker (Moria): Aule weeping before the Seven Fathers
- `mgoto 37527` Silver Lace Alley: 3D relief: Aule shaping the Seven Fathers (Meshy model)
- `mgoto 37979` The Royal Antechamber (Moria): the dwarf king with his foot on an orc (picture relief)
- `mgoto 96670` Hall of Flame (Moria): the smoke-stained wyrm
- `mgoto 96694` The Graven Throne: jade arches engraved with dwarves at work
- `mgoto 37989` The Great Throne (Moria): sable and purple hangings
- `mgoto 80001` The Great Hall of Celepharn (Weathertop): carved scenes of the Dunedain lords
- `mgoto 79993` The Vaulted Hallway (Weathertop): the Citadel of Fornost frieze
- `mgoto 5120` An Ancient Tunnel (Weathertop): early Men hunting and making fire
- `mgoto 5122` The Sacked Chamber (Weathertop): a lord's entombment in ochre
- `mgoto 17279` Inside the Burial Mound (the Ettenmoors): elves and Men against Angmar
- `mgoto 17928` Chamber of the Trolls (the Troll Warrens): crude red troll murals
- `mgoto 118719` Troll Hall (the Ancient Broken Road): crude red troll murals
- `mgoto 100838` Entrance to a Dreadful Cave (the Old East Road): BBT: soot and charcoal marks
- `mgoto 15298` A Dimly Lit Cavern (the Redhorn Pass): the sage's golden plaque

Painted ceilings (seen from inside, first person; the play camera hides ceilings):

- `mgoto 13371` Stately Concourse: sky dome, pale blue with clouds
- `mgoto 37451` Vault of Glory: dome mosaic of a dwarven rout of orcs
- `mgoto 2085` The Chamber: Nagrorh's dome of gold and silver stones
- `mgoto 37765` Watcher's Hall: Durin's seven silver stars on black
- `mgoto 37460` Vault of the Maker: Aule shaping the Fathers

The dwarf king statues stand among a dwarven statue's models (any dwarven statue room, by its hash).

Second search (2026-10-17; full list storage/feat17-murals-2026-10-17/second-search.md):

- `mgoto 9634` A Chamber Hollowed out of the Earth: the battle picture around the niche (Men, men_battle)
- `mgoto 3974` Inside the Old House (Fornost): the Citadel of Fornost mosaic on the south wall
- `mgoto 80007` The Eastern Hall of Heraldry (Weathertop): kings of Arnor (men_kings)
- `mgoto 5616` The Hidden Passage (the Old East Road): burial ceremonies carved in stone (the entombment picture)
- `mgoto 795` A Small Chamber (the Lhun Valley): dwarves fighting dragons (dwarven)
- `mgoto 37516` The Tomb of Duraz II (Moria): scenes of a dwarf lord's life (dwarven)
- `mgoto 37825` Vandalised Salon (Moria): smashed carvings (defaced dwarven)
- `mgoto 13974` Private Tomb (Dunland): the owner's life and conquests (Dunlending)
- `mgoto 13400` Hall of Celebration (Eregion): hammered bas-reliefs (now elven; was the Men's own)
- `mgoto 8071` White Hall: paintings of Elven lore (elven)
- `mgoto 115911` Black Cavern (Dol Guldur): white war pictographs (orcish)
- `mgoto 38150` Large Cavern: blood-red eyes and orc slaughter (orcish)

Generic murals by look (a few rooms each; full list: storage/feat17-murals-2026-10-17/by-look.tsv):

- dwarven (54 rooms): `mgoto 38` Gabil Tumundum, `mgoto 5106` End of Orchabal's Fissure (the Old East Road), `mgoto 5128` Before Athoin's Vault (Weathertop), `mgoto 8138` Large Corridor (the Misty Mountains)
- dwarven_defaced (7 rooms): `mgoto 37083` Shaman's Chamber (Moria), `mgoto 37398` Switchbacks (Moria), `mgoto 37843` Abandoned Hall, `mgoto 37947` The Royal Way (Moria)
- orcish (27 rooms): `mgoto 8118` Inner Caves (the Misty Mountains), `mgoto 12879` In a Small Hut, `mgoto 15294` Tunnel into the Mountain (the Redhorn Pass), `mgoto 15932` A Dark Altar (the Ancient Broken Road)
- trollish (2 rooms): `mgoto 6919` Sinister-looking Cave (the Old East Road), `mgoto 96476` Lowly-Lit Hall
- elven (14 rooms): `mgoto 1496` Elven Stronghold (the Road to Grey Havens), `mgoto 12086` In the Corridor (the Swanfleet), `mgoto 13341` A Carved Corner (Ost-in-Edhil), `mgoto 13348` Hall of the Mirdain (Ost-in-Edhil)
- mannish (13 rooms): `mgoto 4975` The Entrance Hall, `mgoto 5280` A Burial Crypt (the Old East Road), `mgoto 7874` Dark Tower (the Ettenmoors), `mgoto 7881` Quarters (the Ettenmoors)
- dunlending (2 rooms): `mgoto 13396` Painted Cave (Eregion), `mgoto 18796` Chieftain's Hut (Dunland)
- (the kind's own: Men) (71 rooms): `mgoto 242` Bend in the Trail (the Lhun Valley), `mgoto 805` A Dark Corridor (the Lhun Valley), `mgoto 806` Stairs of Stone (the Lhun Valley), `mgoto 2152` Temple Crypt (the Road to Grey Havens)

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1185–1197

- **FEAT.17 Murals: carvings, paintings and scrawls on the walls where the text names them** (F M · U H · I M · C M)
  *the user, 2026-10-08: "may be murals etc?", then "Add Murals to the todo list"*. Nothing draws a wall's carving
  or painting today. The Moria readings alone count 51 rooms with one (docs/meshy_moria.md, section 1: "bas-reliefs
  of heroes and battles, rune lines, silver inlay, frescoes, gem-studded murals; orc scrawls, the Red Eye, red runes
  in ash, skulls"); the Ettenmoors' burial mound has "The walls and floor are frescoed" (the cloud place reading of
  2026-10-08), the Trolls' Door "Red Eye painted on the irondoor". Not designed yet. Wanted: (1) a count map-wide of
  rooms whose text names a mural, relief, fresco, carving, inscription, runes or a daubed sign, by who made it
  (dwarven, elven, Men of Arnor, orcish) and whether it is whole or defaced; (2) how it is drawn: a wall panel that
  stands in place of one plain wall piece of the room's kit (as the kits' wall variants do, chosen by the room's
  words instead of by the seed), or a decal over the wall, for both renderers; (3) a first set of pieces: a dwarven
  bas-relief, a dwarven rune band, a fresco of a battle (Arnor), an elven carving, an orc scrawl with the Red Eye,
  a defaced relief; (4) which wall of the room carries it, from the text where it says ("on the north wall"), else
  the wall the camera sees. With the orc and troll sets (meshy_moria.md E, F, G).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
