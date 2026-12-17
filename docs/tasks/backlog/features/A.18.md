---
id: "A.18"
kind: "feature"
status: "needs-review"
priority: "P2"
area: "assets"
legacy_id: "A.18"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5987-6037"
---

# A.18 Replace every Standout 7 body

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5987–6037

- **A.18 Replace every Standout 7 body** (F H · U H · I H · C XL) *the user, 2026-10-09: "We need to actually replace
  all standout 7 models, eventually. They are too cartoonish, too bright. Their style does not fit. ... Mark all standout
  7 models for replacement. ... Quaternius is ok."* All 49 bodies under `assets/creatures/standout7` are marked for
  replacement (sheet: archive: captures/bodies-standout7-2026-10-09.png (git tag docs-archive-2026-10-21)); Quaternius stays. Each replacement takes over the
  uses listed (player races from `data/races.json`, mob kinds from `data/creature_catalogue.json`, named mobs pinned in
  `data/mobs/notables.json`), in the muted Tolkien look (Freyja's paintings, A.11), rigged for the shared library.
  The player bodies are A.14's first batch (at least a man and a woman for every playable race); the rest by use, most
  named first.
Built 2026-10-09..11 (history in docs/history/todo-done-2026-10.md): the 49 Standout 7 bodies replaced by Meshy bodies (16 players, 40 common, townsfolk fallback, 63 named mobs re-pinned, shadow-bodies' 16, the last six), no Standout 7 body in any pool or pin; weapons from MumeDB (user: "Only the ones that have only standout 7 and known descriptions"), zone_models rebuilt, Bree tower and rigged blacksmiths; tools/blender/close_fists.py closes the fingers and adds knuckle marker bones (user: "on the screenshot neither open arms nor closed actually \"hold\" the weapon"); the moss cottage is off the garden cottages (user: "unless we know there is alchemist or elf sage somewher out in the wild, do not use it"), placed only at Silglin's Laboratory (103028); the per-file list of the 49 bodies and their uses is archived.
  - **How, decided 2026-10-09** (the user): Meshy with its biped rig, animated by the shared library (the trolls',
    orcs', hobbit's and giant's road), about 30 Meshy credits a body.
  - **Order, decided 2026-10-09** (the user): first one player body per race and sex, 16 (a man and a woman for each of
    the eight playable races; the orc, troll and dwarf women are missing today), about 480 Meshy credits; then A.14's
    first batch; then the mobs.
  - **Open hands** (the user, 2026-10-09: "the models generated somehow have open hands. This will probably cause issues
    holding swords and staves"). Checked: the prompts ask for fists, but most pictures show half-open hands and Meshy keeps
    the picture's hand; the rig has one bone per hand, no fingers (sheet: archive: captures/hands-meshy-2026-10-09.jpg (git tag docs-archive-2026-10-21)).
    **Decided 2026-10-09** (the user): no credits for it, the existing bodies stay: try a Blender script that bends one
    model's fingers into a fist, and check whether the animations (a weapon in the hand) work with the hands as they are.
    **Next, after the user has tested it** (the user, 2026-10-09: "Put in TODO after testing. I am not sure how it looks
    like. Possibly, add both models in demo.sh with open and closed arms. Name accordingly"): in ./demo.sh, under the
    proposed looks, "Trial: man warrior, open hands (as made)" and "Trial: man warrior, closed fists (close_fists.py)"
    (Man_Warrior_Male_Meshy.glb and Man_Warrior_Male_Fists_Meshy.glb; wield a weapon to compare). If the user likes the
    fists: run close_fists.py over every rigged Meshy body (131; the originals kept in storage/meshy/), with `--bend 0`
    (markers alone) where the hands are closed already (the dwarf warrior's), and send a hands sheet; then drop the two
    trial rows. The Tripo bodies (no fingers either) want the markers too.
  - Open questions: next, A.14's caster and scout bodies (34, about 900 Meshy credits) or the Standout 7 bodies the mobs
    still use most (the townsfolk fallback first)?
  - **Asked 2026-10-09** (the user: "Please, replace last standout 7 models. And make demo.sh always load all models
    used in the game, plus an additional list of \"specials\", like the one with the fixed hand."): six bodies (Tom
    Bombadil; a hooded wraith for the wraith pool, the Ebon Wraith, the Dunland vellum spirit and Willow's soul; a
    ghostly knight for the ghostly captain and the spirit knight; a shapeless shadow for Unqalome; Nagrorh the vampire;
    a dwarven statue with a visored helm), about 160 Meshy credits; then no Standout 7 body in any pool or pin. The
    demo studio lists every body the game uses, read from its own tables, and a list of specials (data/demo/specials.json).
    **Done 2026-10-09** (branch last-standout): the six bodies (156 credits), no Standout 7 body in any pool or pin;
    the studio's "Every body in the game" and "Specials" groups. Open: whether the Standout 7 pack's files stay (tests
    and tools still load them as fixtures), and its weapons (data/weapons.json) are still Standout 7's.
  - **Asked 2026-10-10** (the user: "Added ruin catacom, may be a great entrance to underground 'ruin' places. Exit
    down."): the Meshy community Ruined Catacomb Entrance (CC0) at outdoor ways down into underground ruins. Chosen
    from the data (docs/catacomb-entrances.md: 27 clear, 17 doubtful); **the user, 2026-10-10:** the 27 clear ones.
    **Done 2026-10-10** (branch catacomb-entrance): 16 of the 27, the places entered by that very way down (a space's
    new `stairwell_model` in data/overlays/spaces.json, the catacomb at the anchor's stairwell in place of the built
    stair head). Open: the other 11 lead into places entered elsewhere (Fornost's and Ost-in-Edhil's instances, the
    Rocky Plains' crypt behind its gate, Rohan's Battlefield Tomb, the Strange Hill, the Ruins of a Fort, A Circle of
    Stones, End of Animal Track, Sheared Observatory, Ruined Tower 5586), where the way down is the room's own way
    (RoomWays): a catacomb there wants a way piece of the room's kind, not wired.
  - **Thirteen Meshy community imports, done 2026-10-10** (new-imports c537170f; the user: "New imports: better death
    trap sign, new tower to replace most of our white towers, prison cage, cave entrance with a door, boat, a few more 2
    storey cottages", then "Take all of them, assess where to use"): census on adra.xml: tower 5, ruined tower 5, white
    tower 2 (Mindon, Elostirion), guardpost 2, cottage 23, cave door 24, ruin 3. Not looked at in the game's view. The
    iron cage stands on the floor (the map has only two small hanging cages).
