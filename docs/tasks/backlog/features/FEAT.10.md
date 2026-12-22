---
id: "FEAT.10"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1114-1117"
closed: "2026-11-02"
---

# FEAT.10 A switch to hide spiders

## Current triage

Built on 2026-10-17 as the user decided (below); waiting for the user's look in the game (see the Handoff).

Evidence: ["TODO.md:1114 (live snapshot 2026-10-12)"]

## Decisions, 2026-10-17 (the user, feature discussion): build it

1. Stand-in: a **ladybird** (the user: "Божьи коровки / Coccinellidae"). No ladybird model exists; the existing rigged
   Tripo beetle (assets/creatures/tripo/Beetle_Tripo.glb) is repainted as a material variant: a muted red shell with
   black spots, not cartoon bright. A real ladybird model may replace it later (Tripo, only with the user's yes on the
   price).
2. Scope (the recommended option, the user may overrule): spider figures are drawn as the ladybird at the same size and
   place, still clickable with the same figure verbs; webs and cocoons drawn as plain mist or vines; the text (names,
   room lines, Log, Transcript, details dialog) stays MUME's, so the game is never misread.
3. Which mobs are spiders comes from the mob database (data/mobs/mobs.json: a flag or the creature kind), not from the
   client guessing names at runtime.
4. The switch: Settings > Comfort, "Spiders as ladybirds", off by default, per profile (copied with FEAT.9's groups).

## Handoff / resume

Updated: 2026-10-17 (Europe/Berlin).
Branch/worktree: `feat10-spiders-ladybirds-2026-10-17`, `/home/db/mume/mume3d-feat10` (cut from origin/main 3995fe595,
with origin/feat-discussion-2026-10-17 @ bfe1e8512 merged).
Status then: needs-verification (headless only: nothing seen in the game).
Implemented:
- The ladybird: `assets/creatures/tripo/Ladybird_Tripo.glb`, made by `tools/ladybird_variant.py` from
  `Beetle_Tripo.glb`: the mesh, rig and clips (Idle, Walk, Death) unchanged, the one texture repainted by carrying each
  texel back to the body: the top of the body behind the head a muted madder red (132, 50, 38 before the beetle's own
  shading), seven round black spots mirrored on the shell, a black pronotum with two pale patches, head, legs and
  underside near black. No "beetle" in its name, so the crawlers never pick it. Provenance: the Tripo pack's entry in
  `data/asset-provenance.json` (files with sha256 and a note); no generation, no credits.
- Who is a spider: the mob database's own `race` "spider" (`data/mobs/mobs.json`), already filled for all 16 spiders
  with its source (`sources.sides.race`: "name" from the import, "wiki" for Mormaeg); no mobs.json change was needed.
  The weavers are elf/man, not spiders. Players are never swapped. `SpiderComfort.is_spider()`.
- The swap (`src/runtime/session/spider_comfort.gd`, `RoomOccupantsBodies.appearance_for()`): while on, a spider's appearance
  takes the ladybird model at the spider's own height (with the catalogue's size words), tint and side, dropping the
  spider's clips; the plate, id, ring, place and verbs stay. Turning it on or off rebodies the standing spiders at once
  (`RoomOccupants.refresh_spiders()`); the theory mobs (Developer, "Mobs where they belong") take it when next built.
- Webs and cocoons: a cobweb prop is the ivy (`build_vine()`), hanging cocoons strands of ivy from the same height,
  cocoons and egg-sacs on the floor a low pale mist (`RoomObjectView.build_cocoon_comfort()`); the dark woods' webs
  between trunks sagging ivy (`TerrainDressing.vine_mesh()`); a web across a way a plain mist veil
  (`RoomDoors.web_colour()`). All redrawn in place (`ProfilesController.switch_spiders()`, group `spider_signs`).
- The switch: Settings > Comfort > "Spiders as ladybirds" (`game.spiders_as_ladybirds`, `main_menu.gd`), off as
  shipped; the profile's `prefs.spiders_as_ladybirds`, read when a profile is played and written when switched; with no
  profile it holds for the session only. Copied with a profile's settings (`ProfileStore.import_from()` copies prefs),
  so FEAT.9's groups need only keep "prefs" in the settings group.
- Text: nothing changed; names, room lines, Log, Transcript and details stay MUME's.
Validation: `tests/spider_comfort_smoke.gd` (fast tier), 38 checks: the database's spiders and non-spiders; a forest
spider rebodied to the ladybird and back at the same height with its plate, picked by `figure_at()`, a tiny spider
coming in while on is the ladybird; a magpie untouched; cobweb, hanging and floor cocoons, woods' webs and the veil each
way; the Settings entry off as shipped, a profile's pref turns it on, the check off and saved, a copied profile takes
it. `tools/quick_gate.sh spider_comfort_smoke settings_window_smoke occupant_bodies_smoke` PASSED (6 of 6 with
architecture_smoke, scripts_compile_smoke, overlay_source_smoke).
Not verified: the look in the game (the ladybird at a spider's 0.45 m and larger sizes, its spots and red under the
game's light, the vines and mist in a dark wood and at Mormaeg's), Forward+ vs Compatibility; a prop merged into a
room batch (if any are) would only change on the room's next build. The ladybird was checked only as a top-down
software picture of the painted texture (`tools/ladybird_variant.py --preview=...`).
Next: the user's look (a Mirkwood dark wood with spiders and webs, Mormaeg's lair); then the FEAT.9 merge in
Settings > Comfort (expected small: one add_check in `main_menu.gd`).

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1114–1117

- **FEAT.10 A switch to hide spiders** (F M · U L · I M · C S) *the user, 2026-10-07*: "we need a flag to hide spiders
  and replace them with something harmless :)". A profile setting; spiders (bodies, and their webs and cocoons if
  wanted) drawn as something harmless. **Open questions:** what stands in for a spider; whether webs, cocoons and
  the spider's name in room lines change too; where the setting sits (FEAT.9's section?).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
