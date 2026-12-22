---
id: "Y.21"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.21"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5748-5783"
closed: "2026-10-29"
---

# Y.21 Wall and floor materials per room

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5748–5783

- **Y.21 Wall and floor materials per room** (3.2; M; high): the readings' walls, floors, masonry by culture and wear
  (Y.17's first half) instead of the terrain's and region's defaults; today every built wall above ground is the
  dungeon kit's dressed stone, a wooden hut's included, and every indoor floor paving
  (archive: readings-proposals/materials.md (git tag docs-archive-2026-10-21)). Step 1 (data) built 2026-10-04: tools/readings_materials.py writes
  data/overlays/readings_materials.json, not loaded (it needs an OverlaySchema validator): 7,957 rooms; walls of 3,242
  (dressed stone 838, hewn rock 756, timber 502, living rock 485, earth 239, marble 163, rough stone 156, brick 53, hide
  32, wattle 13, living wood 5), floors of 2,832 (earth 915, flagstones 837, planks 377 ...), culture (mannish 1,379,
  dwarven 1,210 ...) and wear (ruined 1,030, neglected 936 ...). Next: load it, `family` into `masonry`, then the walls'
  tones and the floors (materials.md, "The proposed drawing step").
  - Open questions: timber walls (502 rooms) need new wooden wall pieces or a wood grain on today's wall: which? Keep
    the building fill (1,077 rooms take their building's walls)? Rough stone and earth their own look, or tinted cave
    rock for now? Carpets and rushes as floor tints or as props? Is the culture vocabulary right?

  **The user's answers, 2026-10-04 (to the Coordinator):** (1) timber walls as new wooden wall pieces (an asset search); (2) keep the
  building fill; (3) rough stone and earth get their own looks; (4) carpets as rug props where named, rushes as a floor
  tint; (5) the culture overrides the region's masonry.
  Step 2 (drawing) built 2026-10-05 on y21-materials-draw (archive: readings-proposals/materials.md (git tag docs-archive-2026-10-21), "As built: step 2"): the
Step 1 (data, readings_materials.json, 2026-10-04) and step 2 (drawing, 2026-10-05, branch y21-materials-draw; archive: readings-proposals/materials.md (git tag docs-archive-2026-10-21) 'As built: step 2') built; the 2026-10-04 questions are answered below; history in docs/history/todo-done-2026-10.md
  sand); rug props where the words name them (16 rooms on adra.xml, the quote as evidence). Nothing rendered: the look is
  unverified, and the GPU compile of the terrain shader (capture tier) is owed.
  - Open questions: the look wants captures (asked for first): a timber hut, a rough-stone and an earth room, a pale
    marble hall, the plank, earth and rushes floors. Hide (32 rooms, tents) and wattle (13) still draw the kit's stone
    (wattle tinted as plaster): cloth walls for tents? Should the crude cultures' natural rock also reach orc rooms above
    ground outside a region of masonry (left as today: 125 rooms)?
  **Decided 2026-10-05 (the user left these to the Coordinator):** tents with hide walls (32 rooms) get cloth walls;
  orc and troll rooms above ground keep today's walls (no word asks for rock); a roofed room gets a vaulted ceiling only
  where its words name a vault or arch, not because its masonry is new (undo that default). Approved, not started.
  **Tents' cloth walls built 2026-10-10 (wire what's read, package 5, branch readings-p5-built), unseen.** The `hide`
  walls hang as cloth from a ridge line between poles in soft folds (WallPieces.build_cloth(), the kit's module, a
  doorway and a tied-back flap variant): canvas or leather by the words their evidence quotes (MaterialRule.tent_look():
  canvas, cloth or linen first, then leather, skins, hides, furs; a padded or upholstered lining keeps the kit's walls).
  Of the layer's 32 hide rooms: canvas 14, leather 12, padded linings 6 (the Training Room's building fill and its own
  room). No wall kit under a cloth look (WallKitRule.kit_for() already drops one under any look). No asset fitted (no
  cloth wall piece in assets/; the survival tent is a whole tent). tests/tent_walls_smoke.gd. Not done here: the
  vaulted-ceiling default and a tent's cloth roof (look_sky decides a roof; untouched).
  Open questions: the look (fold depth, the canvas and leather tones, both renderers).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
