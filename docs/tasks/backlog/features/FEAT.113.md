---
id: "FEAT.113"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
legacy_id: "FEAT.113"
owner: "Vegetation"
stage: "in-progress"
branch: "fix/1395-far-shrubs-1221"
worktree: "mume3d-plants"
stage_note: "Taken over 2026-12-21 (the user: Pick up vegetation track). FIX.1395 first, then the remaining plants, then the trees. Inventory: <storage>/topics/vegetation-1221/INVENTORY.md"
assignment: {"session": "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24", "name": "Vegetation", "machine": "archalpha", "worktree": "mume3d-plants", "branch": "fix/1395-far-shrubs-1221", "started": "2026-12-21T22:17:10Z"}
---

# FEAT.113 — Bushes: the Kenney bushes replaced by the Meshy rustic set and the Quaternius megakit
## Goal and scope

The user, 2026-10-25, on a capture of a hedge gate (4590 north): "Our default bush or brush models are crap. ... It looks
too shiny and too lowpoly for the picked style ... try to replace it." Then: "do not retire it completely yet. Can we
replace bushes?" and "do the bush models over meshy anyways". Later: the Quaternius packs "should likely extend the lower
tier graphics settings".

Scope: the Kenney Nature Kit's bushes (plant_bush, plant_bushLarge, plant_bushSmall, plant_bushDetailed,
plant_bushTriangle, 16-104 triangles, 0.2-0.36 native) under NatureKit's role names (callers unchanged), the hedgerow's
masses (HEDGE_MASSES) and the pools that drew them. The Kenney kit stays for trees, rocks, grass, logs. Client only, no
bake. Owned paths: src/runtime/rooms/nature_kit.gd (PIECES' bush roles, HEDGE_MASSES, bush_mesh()/with_lod()/clump_of()),
src/runtime/ground/palette.gd + src/runtime/world/shaders/palette_cutout.gdshader (cut-out cards), tools/blender/bush_reduce.py,
tools/bush_lineup.gd, assets/props/meshy-rustic-lod/, assets/nature/megakit-bushes/.

## Acceptance

- No Kenney bush is drawn anywhere (roles, hedgerows, bands, door leaves, portal thickets).
- The full rustic mesh is drawn only near the camera; hedgerow masses, rows and Barrier detail Light draw reduced copies.
- Triangles at a hedge side and a brush side within reason of before (numbers below); draws unchanged.

## Validation

`tools/quick_gate.sh barrier_preload_smoke borders_smoke growth_barrier_smoke growth_doors_smoke props_smoke
variance_smoke graphics_settings_smoke` (GATE_JOBS=2): PASSED, 10 of 10, 2026-10-25 (log
storage/tmp/indemma-gate-201554). growth_doors_smoke needed RoomDoors.hang_growth_leaves()' `most` 2.6 -> 3.4 in
GrowthDoorway (the rustic masses are lower for their length; a leaf still stands at least 1.9). No map tier (package 8
held the heavy slot).

## Decisions and evidence

**Lineup** (tools/bush_lineup.gd, off screen, eye level, palette as in rooms; storage/tmp/bushes/lineup/:
bush-lineup-all-*.png every model, -raw own materials, bush-lineup-after-*.png the roles and masses):
- Kenney: 16-104 triangles, flat faceted cards. Rustic A-F: 3,760-4,141 triangles (Godot's own import LOD stops at about
  70 %: the UV seams), low wide mounds (height : length about 0.45). Wide 6,000, Double 6,000 (no import LOD).
- Rustic Thorn Bush Dry (3,184): two crossed sticks and a tuft, not a thorn bush: not used (a Meshy gap below).
- MegaKit Bush_Common (900): red autumn leaf cards, alpha-tested; Bush_Common_Flowers (1,368): green with mauve flowers,
  good; Plant_1/_Big an agave, Plant_7 ground flowers, Fern_1 a palm-like fern: not Middle-earth bushes.
- Ultimate Stylized Nature (Quaternius, CC0; keep/downloads/quaternius-ultimate-stylized-nature): Bush, Bush_Large,
  Bush_Small and their _Flowers (190-480 triangles, flat colour, solid). Its glTF folder was still downloading and the FBX
  and .blend need a Textures folder that was not there: converted they came out white (bush-lineup-all-5.png). Not wired;
  the Light tier's candidates below.

**Roles -> models** (NatureKit.PIECES; widths along the model's long side, z):

| Role | Model | Drawn | Triangles (full / reduced / far) |
|---|---|---|---|
| plant (the leafy shrub) | Rustic_Bush_A | full + LODs | 4,141 / 800 / 240 |
| bush | Rustic_Bush_B | full + LODs | 3,760 / 800 / 240 |
| bush_small | Rustic_Bush_D | full + LODs | 3,772 / 800 / 240 |
| bush_large | Rustic_Bush_Wide | full + LODs | 5,999 / 800 / 240 |
| bush_triangle | Rustic_Bush_E | full + LODs | 4,079 / 800 / 240 |
| bush_c, bush_f, bush_double (new) | Rustic C, F, Double | full + LODs | ~4,000-6,000 / 800 / 240 |
| bush_dry, bush_dry_b, bush_thorn (new) | Rustic C, F, E, `albedo` d8c79a / cdb98f / a89a7c | reduced + far | 800 / 240 |
| hedge_leaf_a-f, _wide, _double (new) | the rustic copies | reduced + far | 800 / 240 |
| bush_flowering (new) | MegaKit Bush_Common_Flowers | as made, cut-out cards | 1,368 |
| HEDGE_MASSES scrub/hedge/tall (12) | four copies of one rustic bush each (dry for bramble/thorn), stacked | mass + far mass | 3,200 / 960 |
| HEDGE_MASSES wood_* (3) | their tree crowns only (the Kenney bushes taken out) | as before | as before |

Pools: UNDERGROWTH.shrubs + bush_c, bush_f; new UNDERGROWTH.flowering (a meadow, TerrainDressing.dress_field() variant 1)
and UNDERGROWTH.brush (dress_brush(): dry and thorny first); HEDGE_PLANTS, HEDGE_LEAFY, the "hedge" accent
(RoomBorders.ACCENTS), BandGrowth.BAND_UNDERGROWTH and PortalIcon thickets take the reduced copies.

Real sizes: entries carry the models' measured native sizes; callers still ask their own heights (a shrub thicket 0.75-1.35,
a hedge 1.2-2.6). The rustic bushes are wider for their height than the Kenney ones (about 2.2 : 1 against 1.7 : 1), so a
bush asked 1.2 m high stands 1.6-2.7 m long; the scatter's clearance (MAX_FOOTPRINT 2.6) turns the widest away. A role's
stature (0.6 / 1.2 / 2 m) is not yet a field of its own: scale_for() would have to change for every caller.

Matte: every bush draws through Palette.shade (palette.gdshader: ROUGHNESS 0.94, SPECULAR 0.15) with the Meshy normal map;
the Kenney "shine" was its flat pale faces, which are gone. The MegaKit cards take Palette.CUTOUT_SHADER (both faces,
alpha scissor at the source's cut-off), chosen in Palette.shade() for any source with an alpha scissor.

**Levels of detail**: tools/blender/bush_reduce.py decimates each rustic bush to 800 (_Lod) and 240 (_Far) triangles,
geometry only, in the source frame (assets/props/meshy-rustic-lod/, provenance meshy-rustic-bush-lods). NatureKit.with_lod()
appends them to the full mesh as Godot LOD levels (key BUSH_LOD_ERROR 0.012 of the height, x3 for the next): a plant
1.2 m high draws 4,141 triangles to 15 m, 800 from 20 m, 240 from 70 m (tools/bush_lineup.gd --lod, Forward+). Barrier
detail Light makes every role its reduced copy (+ far level). A mass gets its far copies as its own LOD (clump_of(), FAR
meta). BarrierPreload makes all of it on its worker (from_scene() -> bush_mesh(), making_entry() reads the setting first).

**Triangles and draws** (world_capture eye views, 1600x900, desktop NVIDIA under xvfb; before = 8a8dc6ce6):

| View | Renderer, detail | Before draws / tris | After draws / tris |
|---|---|---|---|
| gate 4590 north (hedge) | Forward+ full | 896 / 767 k | 927 / 991 k |
| | Forward+ light | 896 / 766 k | 926 / 990 k |
| | Mobile full | 801 / 767 k | 810 / 1,001 k |
| | Mobile light | 800 / 766 k | 809 / 994 k |
| Bree 117089 north (hedge side) | Forward+ full | 1,172 / 1,612 k | 1,164 / 1,835 k |
| | Forward+ light | 1,157 / 1,612 k | 1,155 / 1,835 k |
| | Mobile full / light | 1,523 / 1,612 k | 1,517 / 1,835 k |
| brush 114041 north | Forward+ full | 1,942 / 5,162 k | 1,953 / 5,041 k |
| | Forward+ light | 1,894 / 4,993 k | 1,903 / 4,951 k |
| | Mobile full | 1,551 / 5,162 k | 1,563 / 5,041 k |
| | Mobile light | 1,505 / 4,993 k | 1,516 / 4,951 k |

Draws +0-3 %; triangles +14-30 % at hedge sides (the masses: 3,200 near against the Kenney masses' crowns), -1 to -2 % at
the brush side. A first build without far copies stood at 1,426 k at the gate: the far levels took 435 k off. Light changes
little now, since distance already picks the reduced copies; it matters near the camera.

**Captures** (eye level, Forward+, before/after): storage/tmp/bushes/before/ and after/: gate4590-n/-ne, bree-117089-w/-n,
brush-114041-n/-e, forest-114287-n/-s, meadow-2396-n/-e. 2396 turned out marshy (reeds, no shrub in view); 114287 and the
brush views are dark woods where little of the bushes reads; the gate and Bree show the change.

**Graphics tiers (proposal, the user 2026-10-25: the Quaternius packs "should likely extend the lower tier graphics
settings")**:
- Full (Forward+ Auto): the Meshy rustic bushes as wired here, full near / 800 / 240 by distance; later the new Meshy bushes.
- Light (Mobile and Compatibility Auto, the laptop): now the rustic reduced copies (800 / 240). Proposed: the Ultimate
  Stylized Nature bushes (190-480 triangles, flat colour, solid, no alpha test) once its glTF download and textures are in:
  Bush -> bush, Bush_Small -> bush_small, Bush_Large -> bush_large / hedge leaves, *_Flowers -> bush_flowering (the MegaKit
  cards cost alpha-test overdraw on a weak GPU). Mechanism ready: an entry's "light" path (making_entry()) would name the
  Quaternius file instead of the reduced copy. Trees the same way later (the Stylized Tree pack).
- Not proposed for Light: MegaKit Bush_Common (red cards, 900 triangles, alpha test).

**Meshy** (the user: "do the bush models over meshy anyways"): not generated. No MESHY_API_KEY in this session's
environment or ~/.claude.json, so the balance could not be read; the memory note says the credits reset about 11-06.
Cost per model: a picture 3 credits + image-to-3D about 30 = about 33, plus the reduced copies (free, bush_reduce.py).
The set that would fill the gaps, in order: (1) a dense field-hedge segment, 2 m high, 4 m long, closed at the foot
(hawthorn/hazel, the masses' job today); (2) a hawthorn shrub in leaf, rounded, 2 m; (3) blackthorn/sloe, darker, denser,
1.5 m; (4) a gorse/broom heath bush with yellow flowers, 1 m; (5) a dry thorn bramble tangle, low and wide, for brush and
thorny sides (the rustic Thorn Bush Dry fails this). Muted earthy house style (tools/meshy/family.json), matte; each a
reduced copy at 500-800. Paid steps wait for the user's go-ahead on the cost (AGENTS rule 8).

## Handoff / resume

Updated: 2026-10-25 (Europe)
Commit: branch nature/bushes (see the report's SHA)
Implemented: the roles, LODs, masses, cut-out palette, pools, provenance, store packs props + nature pushed.
Validation: quick gate PASSED (named smokes above); captures and numbers above.
Next action: the user's look at storage/tmp/bushes/; then the Ultimate Stylized Nature bushes as the Light tier once
their textures are downloaded; Meshy set after the credit check.
Blockers / unverified: Compatibility renderer not captured; the cut-out shader not in ShaderWarmup's / MapLighting.WARM_FIRST
lists (first sight compiles it); imported rustic_bush_* props (data/props/imported_pieces.json, the `bush` prop kind) still
draw the full mesh without LOD (install.py owns those entries); the laptop not measured.
Proposed TODO / changelog text: Bushes: the Kenney bushes replaced by the Meshy rustic set (full near, 800/240-triangle
copies by distance and for hedges) and a MegaKit flowering bush; Light tier proposal with Quaternius.

The user, 2026-10-25, on the bush lineup (https://claude.ai/artifact/1TPr58cMbr76RjwN1rThgi): the MegaKit models (Bush_Common, Bush_Common_Flowers, Plant_1, Plant_1_Big, Plant_7, Plant_7_Big, Fern_1; also the rustic Thorn Dry in the same picture) "are ok"; "The rest is quite crappy. We need replacements and ok, this will be done on 6th (or 7th) of november." Next: Meshy bush prompts after the credits reset (about 2026-11-06).

## Close vegetation prototype · 2026-12-21

The user asked “Agreed, go on with the high priority group. You refine, DeepSeek implements. Show me before and after in the game, both close up and from a distance. Keep an eye on performance.” “Also, the amount of polygons, real good LOD are defining here as well. Obviously often used piece”. Scope from the audit covers tussock, large grass tuft, dense thicket and Rustic bush roles including hedges. Exclude the angular hydrangea. Keep placement, grounding, clearance, existing aliases, reduced detail and shared meshes. Require clear leaves or blades near, coherent silhouettes at distance, decreasing measured triangle counts under the normal renderer, and matched scene timing and draw calls. Check the same meadow and a dense repeat case on the same GPU. No rollout on a screenshot alone. See docs/plan/land-improvement-track.md and FEAT.700 field margins.

## High priority foliage prototype results · 2026-12-21

DeepSeek implementation study/free-shrubs @ 0be1d0681d relative to b7d2f1540d, local look only. Field comparison under storage/land698/field/comparison (before and after4). Room 2226 staged 1.15 m specimens, 2.45/8/~20 m views. Separate single-mesh GPU probe-fit at 0.45/0.65/1.15/1.25 m, near/mid/far triangles 510/128/32 tussock, 920/176/48 large tuft, 2550/480/126 Rustic B, 2172/480/114 dense thicket. Combined hedges preserve colours, far bounds. 11619 cover_plan_smoke checks pass. 400 staged plants across 4 groups, 450 settle then 3 x 240 frames. Median of run medians 18.97 to 12.49 ms, p95 21.52 to 14.14 ms, scene primitives 2008189 to 1551486, draws 807 to 803. Timings subject to machine load. Close foliage still faceted, thickets lose opacity, grass thinner, one frontal projected area test only, moving transition and normal placements need review. Awaiting look before any release submission.

## Blocker and decorative foliage · 2026-12-21

User's latest exact words: "Tussock wasn't that bad before, actually. Was much more noticable. Also the dense thicket - it actually is much more visible as a way blocker, right? Can we actually keep both? Place thicker versions where we block exits, place smaller ones more to the center of the room, or just around the room etc I see a benefit in replacing tussock, a sit does not have LODs at all right?? Btw, rustic bush B has to go for sure. Decided - get rid of our tussock. What ELSE takes so many polygons for very spread and popular bush?" Retire original tussock and Rustic B visuals. Preserve dense blocker coverage and lighter open planting. Reuse baked thicket variants and existing decorative placements, no navigation changes.

## Antigravity takeover and DeepSeek workflow · 2026-12-21

Antigravity Landscape takes over Land improvement per user. Work only in the free-shrubs worktree on study/free-shrubs local @ 2a0580cfc1, base b7d2f1540d. No submission yet. User said "You refine, DeepSeek implements." "Please, find proper replacements, with proper LODs" "Well, it might be OK to be more expensive in a close up, we need properly working LOD on the distance." "Can you wrap up a bit and pass this work to antigravity session? Teach it how to use deepseek! And instruct to use it a lot". Use DeepSeek heavily as default implementer for every scoped code, tooling, test and repair pass. Antigravity own refinement, acceptance, inspect diffs, independently run checks, compare pictures and review. Use project board only. Read AGENTS.md, tools/status.py brief FEAT.113, inbox and coordinator status. Respect package priority, no concurrent captures or live character. From checkout run ~/.local/bin/dsh headless --permission-mode workspace-write --approval-policy never - < "$OUT/free/NAME.prompt" > "$OUT/free/NAME.log" 2> "$OUT/free/NAME.err" with OUT=<storage>/land698 exported, unique NAME. Local headless profile already configured. Never expose config or private logs. Review final .log and git diff. See $OUT/free/wrapcore.prompt and lodtrial.prompt as examples. Include exact user words, allowed paths, tests/budgets, stopping point. One scoped worker per task, at most two nonoverlapping. No engine, git, landing or messaging by DeepSeek. Follow up with failing evidence, do not hand-edit. You run tools/job.sh, tools/godot_slot.sh and wait_for per rules. Retire original tussock and Rustic Bush B visuals, no Hydrangea. Keep dense blockers vs airy decoration. Existing baked family selects dense on closed sides, both elsewhere. Dense has 162241 closing of 163622 placements, original 2612 tris even at 250m. New dense 2196/540/128, open 2172/480/114. 11673 checks pass field-smoke9, field-block2 GPU evidence $OUT/field/probe-wrap/all.jpg. Dense core still too smooth especially far. No new centre placement. Further field validation needed. $OUT/field/comparison is previous version before blocker changes. Scratch tools/*.gd untracked on purpose, do not stage. Next target six Towers shrubs, 1954/5637 actually placed bush props in 4107 rooms total, 5999–6000 tris still at 45m. See storage/jobs/bush-census1.log and $OUT/free/audit/towers-six.jpg. 8 CC0 tevy.dev candidates in $OUT/free/tevy, originals in original/, metadata models.json. Meshopt and KTX unpacked for Godot. $OUT/field/tevy/choices.jpg all 24, $OUT/field/distance/run/godot.log 72/72 measured expected GPU triangles on isolated stage, 4.5/15m visibility thresholds, not integrated in game. Hazel/juniper need cheaper far stage, bilberry/heather reach 88. Compare in-game up close, mid, far, camera travel, batch/culling, shadows, alpha and frame p95. No release without visual acceptance, independent review and gate. Prior release work 5db442f6d2 and 9143982ec8 confirmed by coordinator. Preserve next release zoom, travel and hill/road follow-up FEAT.699.

## Corrected Antigravity recipient

User confirmed Vegetation Models Code Migration (5d807855-35d8-466d-b2ab-9113382142e6) is the intended session. This supersedes Antigravity Landscape (d4b4bef6), which was stopped. Same checkout, evidence and DeepSeek workflow as above.

## Note 2026-12-22

2026-12-22: next small-plant job after FIX.1395: the light set's bushes and hedges draw lime with large flat facets beside near-black trees on Mobile (laptop picture, room 117063, <storage>/topics/aa706/laptop-mobile/bree-day-10-off.png, from Graphics). Cause not traced.

## Note 2026-12-24

User, 2026-12-24, on the before/after game pictures of the new heather, nettles and reeds (rooms 5698, 5804, 4298, with the FIX.1554 colours): 'Yes, all good'. Flowers and clover were not visible in the pictures and are not covered by this.
