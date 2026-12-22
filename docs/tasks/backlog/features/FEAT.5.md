---
id: "FEAT.5"
kind: "feature"
status: "done"
priority: "P1"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1007-1019,1062-1088"
closed: "2026-10-17"
---

# FEAT.5 Dwarven architecture for Moria and the dwarven halls

## Current triage

Two headings explicitly share same FEAT.5. Merge source chunks into one dwarven-kit record; preserve outstanding leaf/arch/pillars/state routing.

Evidence: ["TODO.md:1007 (live snapshot 2026-10-12)"]

## Decisions (the user, 2026-10-17)

- No new Meshy generation this month: integrate the existing dwarven, defiled and orcish kit pieces and Moria props,
  fix in code where needed, and coordinate any fix needing credits with the user first.
- Re-checked 2026-10-17: entries 9 (both door leaves), 12 (`wall-ruined-b`) and 13 (`wall-half-column`, `wall-niche`)
  are installed in `assets/wallkits/dwarven/`; the defiled and orcish kits exist; orc props in
  `assets/props/meshy-orcish/`, Moria landmarks in `assets/props/meshy-moria-gate/`. What is open is wiring (variants,
  leaves by name, stairs and ceilings in the kit's stone, the Blue Mountains' prop-style rule) and the user's look.
- The Blue Mountains' prop rule (the user, 2026-10-17): whole kits are tagged with a style
  (`data/props/kit_styles.json`); the Dwarven Halls of the Blue Mountains (space patch:mume:9349375) draw no rustic,
  timber or ruined model where another is left (`MapProps.any_piece()`); where every model of a kind is of those
  styles the prop keeps them rather than vanish, and the dwarven models still wanted are listed in FEAT.61.
- Parked until credits allow, each with the user's yes and price: the trollish set (meshy_moria.md G, 15 pieces,
  about 225 credits) and the remaining dwarven/orc/fallen-stone props (up to about 40 pieces, about 600 credits).

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1007–1019

- **FEAT.5 Dwarven architecture for Moria and the dwarven halls** (F H · U H · I M · C M) *the user, 2026-10-05/06*,
  with FEAT.3's wall kits. (Two entries carry the number FEAT.5: this one is the kits as built and what they still
  lack; the second, below FEAT.7, is the user's brief and decisions for the whole dwarven kit. Not renumbered:
  CHANGELOG.md and the docs name FEAT.5 for both.) Built 2026-10-06 (branch wall-kits): kits `dwarven` (wall, half wall, corner pier at the
  (kits built 2026-10-06, branch wall-kits; details in docs/history/todo-done-2026-10.md)
  grey of stone. Pieces and prompts: /home/db/mume/storage/meshy/moria (job folders, on the laptop), moria-kit/WALL-PACK.md, the plan
  docs/meshy_moria.md (in git). Left: a dwarven door leaf, stone and iron-bound
  (docs/meshy-generation-list.md 9); the two-sided open archway for `gate_open` (entry 15 there; U, "The outdoor
  doors"); more ruined pieces (12) and the half-column and niche walls (13), which want
  more than one variant a kit; the Meshy dwarven stairs (the renderer builds its own flights, in dungeon stone, as it
  does the ceilings and the doors that are pieces of the wall); the orcish and trollish walls and every Moria prop
  (meshy_moria.md C to H); Moria is too dark in the captures to judge the stone's colour: look at it in the game.

### Source lines 1062–1088

- **FEAT.5 A dwarven kit for Moria, the Blue Mountains and other dwarven places** (F H · U H · I H · C M) *the user,
  2026-10-05*: (the second entry numbered FEAT.5: the brief and the decisions; the first, above FEAT.6, is what was
  built) the user collected Moria's walls, doorways, pillars, props and orcish/trollish dressing in
  docs/meshy_moria.md (from the 1,366 Moria readings); the ranked plan and complete ChatGPT prompts for Meshy T2 are in
  /home/db/mume/storage/meshy/moria-kit/PROMPTS.md, with a folder per picture under /home/db/mume/storage/meshy/moria/.
  The user's decisions (2026-10-05): a plain dwarven base wall with the ruined one as an occasional variant; the
  dwarven family for Moria and the Blue Mountains and other dwarven places (where the crazed dwarves, the overseer
  and the like live); the region's grey tint turned down for these true models so their colours show; landmarks
  wherever any are found (art, known sculptures, specific bridges), as space models like the Grey Havens
  lighthouses or placed centrepieces; new prop kinds (barricade, drum) and replacing the procedural statue,
  campfire, well and bones: yes, not first; dwarven furniture and props at true dwarf size (about 1.35 m dwarves),
  walls and halls on the game's wall grid. First batch 12 pieces (about 180 credits on T2): plain, ruined and
  defiled walls, corner, doorway, pillar, stairs, rubble heap, broken statue, orc firepit, the East-gate of Moria and
  the Doors of Durin. Wired in like FEAT.3: a CaveKit family "dwarven" (and "dwarven_defiled") chosen by region and
  the readings' built_by, used_by and state; tests; a capture for the user before landing.
  - Preview 2026-10-05 built the first dwarven families (replaced by the wall kits of 2026-10-06); history in docs/history/todo-done-2026-10.md
    Lessons: the readings materials layer has no "defiled" state (ruined, abandoned, neglected, worn, forgotten), so
    the defiled wall needs the readings' used_by (orcs, trolls) from the raw readings; ways up and down
    (RoomWaysBuilder) take the generic "worked" kit whatever the room's masonry, so a family must reach them too (in
    the Blue Mountains they showed the dungeon colour map's raw blue once the tint was off); turn the region tint
    off per piece of our own, never per room, or the generic kit's raw colours show.
  - **Props in the Blue Mountains' dwarven city must fit it** (the user, 2026-10-07: "The rustic and timber stuff and
    old stuff do not fit the blue mountains city setting - there things should be well, not new, but not ancient and
    village like"): rooms of the Blue Mountains' dwarven city must not draw rustic, timber or ruined kit models for
    their props. Needs a style tag on the kit items (data/props/meshy_kits/*.json, imported_pieces.json) and a rule
    per place that says which styles its rooms may draw (MapProps.any_piece() picks among a kind's models).

## Closed 2026-10-17

The user, after looking at the landed kits (065670176): "All the elven and dwarven things look great"; closed as done, the user will recheck later. Dwarven props still wanted are in FEAT.61.
