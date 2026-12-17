# FEAT.633 house kit: how other games and tools build towns from modules

Research 2026-12-17. Every claim carries its URL. "[inferred]" marks my own conclusion, not a source statement. "[gap]" marks what I could not find. Honest summary of coverage: Bethesda (Skyrim talk), Epic (Fortnite grid rules, HLOD), SideFX (module syntax), Townscaper (Game Developer article, Boris the Brave) and straight-skeleton papers gave real detail. Manor Lords, Tiny Glade, Kingdom Come, Witcher 3 and Assassin's Creed gave almost no primary technical material through search or fetch (the key talks are video only or paywalled), so those sections say so and lean on [inferred].

Plan compared against: [city-house-kit.md](city-house-kit.md) and [city-house-implementation.md](city-house-implementation.md) (building -> storeys -> wall runs -> bays -> parts; openings reserved first, 4/2 bays, plain adjustable panel for the residual, one owner per shared post, roof planes generated to span plus authored edge parts, stack footing -> base storey -> floor beam -> framed storeys -> top plate -> roof).

---

## 1. Bethesda: Skyrim modular kits (Joel Burgess, GDC 2013)

Source: https://www.gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design

- Module: a kit piece has a footprint (its full bounding volume). It sits inside the footprint and touches its edge only where it joins. Footprints must be multiples of each other across sub-kits: a 512 room tiles with a 256 hall, a 384 room eventually gaps or overlaps. Snap grid about half the footprint so misalignment shows. Character about 128 units tall.
- Corners/joints: strict 90 degree snapping with straight, corner (2-way), T (3-way), cross (4-way) pieces. Alcoves that stick out of the footprint collide with neighbours, so build them inside it. A corner longer on one side than the other breaks loops; fix the piece, do not add a "half-length patch" piece. "Snap to reference" for angled kits leaves gaps, covered by a curved arch. Floor thickness fixed up front, otherwise stacked kits give co-planar surfaces (z-fighting).
- Variety: seven kits, over 400 dungeon cells, two kit artists plus eight designers, about 2.5 years. Cave kit used 200+ times, 7 sub-kits, largest about 50 pieces. Repetition of props is noticed before repetition of architecture. Kits define architecture; props, enemies, lighting define identity. Few unique hero pieces; "glue" kits blend sub-kits; numeric suffixes for variants.
- Process: functional-but-ugly proof pieces first (1-3 weeks), graybox (1-4 weeks), one visually complete piece before variants; stress-test in non-ideal configurations early; helper markers for snap points/doorways; question every requested piece (kit bloat); pivot at centre of ground plane, changing it later costs hundreds of instances.
- Other styles: kits are separate per place (cave, ratway, etc.); same snapping rules, different footprint tables [inferred from the above].
- Distance: not covered.
- Copy: footprint discipline (nothing outside the cell), fixed thickness, corner symmetric on both legs, proof-first with a stress loop, helper markers. Does not fit: Skyrim kits are interiors with 4-way hall topologies; ours are exteriors on a fixed 16-unit room with partial contacts.

## 2. Epic: Fortnite architectural guidelines and HLOD

Sources: https://dev.epicgames.com/documentation/fortnite/architectural-modeling-guidelines-in-unreal-editor-for-fortnite?lang=en-US ; https://dev.epicgames.com/documentation/en-us/unreal-engine/hierarchical-level-of-detail-overview-in-unreal-engine

- Module/grid (cm): wall 512 x 384 x 24 (12 each side of the origin plane), half and quarter walls 192/96 tall; floors and ceilings 512 x 512 x 24; stairs 512 x 512 x 384; roofs 512 x 512 x 384 x 24; trim 512 wide, 964 tall, 70 thick, never beyond.
- Joints: pieces stay inside grid space or they miss the wall top; railings may exceed. Roof overhangs are discouraged inside the roof piece: "model overhangs as separate trim pieces" (less versatile otherwise, costs draw calls but tiles better). Tiling and world-aligned materials hide seams. Accessories (AC unit) may bulge a window piece.
- LOD: each asset has an LOD3 vertex count and an LOD0 maximum (walls: 120/2000 complex, 50/700 simple). Repeats count once toward budget.
- HLOD (Unreal): merges Static Mesh actors into one proxy mesh with an atlased material; one draw call per proxy; clusters can be defined by hand with an HLOD Volume; alpha materials break when textures merge, so disable texture merge for masked parts. Screen size sets when the proxy shows (World Partition page: https://dev.epicgames.com/documentation/unreal-engine/world-partition-hierarchical-level-of-detail-in-unreal-engine, via search snippet only). The overview page does not state transition distances.
- Copy: overhang as separate trim; per-class LOD vertex caps; hand-defined cluster per building (matches our "house shrinks as one unit"). Does not fit: thin 24 cm shells (we want thick reveals).

## 3. SideFX Houdini Labs Building Generator

Source: https://www.sidefx.com/docs/houdini/nodes/sop/labs--building_generator_utility-2.0.html (utility node page; generator internals are on the 4.0 pages, not read). Forum: https://www.sidefx.com/forum/topic/74033/

- Module: named geometry with Weight, Priority and target Module Dimensions (width/height, manual when protrusions skew bounds).
- Floors: each floor has a pattern string. `<A>` repeats a module to fill the available span, `[A]` places once (or N times), `*` marks variations; left and right corner modules per floor (one serves both if only one is set). Variations reference other modules by weighted random; Priority resolves overlap. Hand-placed overrides carry explicit transforms or apply to regions that intersect a second input.
- Input is a low-resolution blockout; output is modular geometry. Fixed vs repeated vs corner distinction is exactly our "reserve openings, fill the rest".
- Roofs/ownership/distance: [gap] (not on the page read).
- Copy: pattern string per wall run per storey (`[corner]<bay>[corner]`) with weighted variants and region overrides, so a designer can force a house. Our plan already has the same split; add weights/priority and an explicit override channel.

## 4. Townscaper / Planet / Brick Block (Oskar Stålberg)

Sources: https://www.gamedeveloper.com/game-platforms/how-townscaper-works-a-story-four-games-in-the-making ; https://boristhebrave.com/2022/12/18/how-does-planet-work ; https://www.boristhebrave.com/2022/04/25/editable-wfc/ ; https://mcvuk.com/business-news/when-we-made-townscaper (via search snippet). Talk: "Organic Towns from Square Tiles", IndieCade Europe 2019 (video, not read).

- Grid: irregular quads from a hex grid split into quads and relaxed; tiles are square puzzle pieces skewed to fit. Selection is Marching Cubes style: tiles are placed by cell corners (the dual grid), so a tile is a corner segment combining into shapes rather than a whole building chunk. Reason in Planet: 8 heights x 4 terrains over 3 corners would be (8x4)^3 tiles, so the lattice trick keeps the set small (https://boristhebrave.com/2022/12/18/how-does-planet-work).
- Tile choice: Wave Function Collapse determines valid tiles per cell and re-evaluates locally on change. Boris the Brave reports (second hand) a fixed priority order: first fitting tile, else closest substitute, deterministic.
- Decoration separate from modules: windows cut with a stencil buffer, chimneys, benches follow; high-priority "recipe" pieces (gardens) only in fully enclosed areas. Rule priority keeps large shapes predictable, small details vary. Reskin would need roughly 500 tiles (Bad North over 300). About 3 months prototype to working.
- Roofs/storeys/jetties: roofs come from the same corner tiles (stairs, arches, roofs are tile types) [inferred; the article does not detail them].
- Distance: none (small toy world).
- Copy: windows as a separate pass over plain tiles (a stencil/decal or cut) instead of one tile per window pattern; corners owned by the grid vertex, not by the wall. Does not fit: corner tiles for irregular quads; we have fixed 16-unit squares where wall runs are already well defined. A dual grid would still help one place: the wall-run joint at a room corner depends on up to four rooms, exactly a 2x2 corner case.

## 5. Manor Lords

Sources: https://rpgcodex.net/forums/threads/manor-lords-medieval-city-building-with-large-scale-battles.133844/page-2 (403 on fetch; developer quote seen only in a search snippet); https://www.pcgamer.com/games/city-builder/manor-lords-burgage-plot ; https://wiki.hoodedhorse.com/Manor_Lords/Burgage_plots

- Reported developer statement (second hand): tried procedural generation but ended with "randomized pre-made buildings"; the free-form plot mechanic from field placement was reused for residential plots inspired by burgage plots; room for backyard extensions. Market layouts reworked into modules (RPG Codex forum repost, treat as secondhand).
- Plot: four draggable corners, houses fit the plot; plots cannot always place a house; many plots look repeated in the same orientation (players complain) per the PC Gamer/gamerguides searches.
- Houses by upgrade level, each level a pre-made model plus extension models [inferred from wiki-level descriptions; not verified].
- Storeys/jetties/infill/roofs/distance/grid: [gap]; no primary technical material found.
- Lesson: even a flagship town builder uses whole pre-made houses with variants and level steps rather than a generator; a free plot shape is what makes towns look organic. Does not fit: free plots; our rooms are fixed squares.

## 6. Tiny Glade (Pounce Light)

Sources: https://80.lv/articles/exclusive-tiny-glade-developers-discuss-bevy-proceduralism-publishers-cozy-games ; https://80.lv/articles/a-look-at-procedural-tower-roofs-in-tiny-glade ; https://80.lv/articles/procedural-windows-in-pounce-light-s-tiny-glade-get-an-upgrade/ ; https://80.lv/articles/tiny-glade-s-windows-roofs-get-updated-ahead-of-the-upcoming-launch

- Facts I could confirm: it started as a procedural wall generator in Bevy; each element has its own pipeline for creation, assembly, morphing, deforming; windows snap together into 2- and 3-panel versions; windows write a signed-distance-to-window vertex attribute that damages the plaster around them (windows are a context pass over the wall); roofs adapt to the footprint, tower roofs are procedural, windows can sit on roofs and on wall-roof edges; half-timber pattern adapts to where windows go (PC Gamer summary: https://www.pcgamer.com/au/games/city-builder/tiny-glade-wont-stop-delighting-me-with-new-discoveries/).
- Corners, joints, ownership, roof algorithm (straight skeleton or not), distance: [gap]. Pounce Light did not publish a technical write-up that my searches reached. The fan wiki shapes.inc is unreliable and not used.
- Copy: the timber frame and window are one design pass (windows decide the frame pattern), which supports our order "openings reserved first, frame fills the rest". Does not fit: free-form vertex walls.

## 7. Kingdom Come: Deliverance, The Witcher 3, Assassin's Creed

- KCD: no environment-art breakdown found. Only that Warhorse used historical records and architects/historians (https://www.techpowerup.com/332381/kingdom-come-deliverance-ii-dev-discusses-building-of-authentic-world ; https://news.xbox.com/en-us/2025/02/04/building-an-authentic-bohemia-in-kingdom-come-deliverance-2/). Modules, HLOD: [gap].
- Witcher 3 / Beauclair: Kacper Niepokolczycki GDC 2017 "Building Beauclair" covers budgets and restrictions, free on YouTube, not readable here (https://www.gamedeveloper.com/design/video-building-beauclair-for-i-the-witcher-3-i-s-i-blood-and-wine-i-dlc ; https://kotaku.com/how-a-witcher-3-city-was-built-1795278023). A secondary write-up claims Novigrad used texture arrays so many objects share texture data (https://80.lv/articles/world-building-of-witcher-3/ via search snippet, unverified). Blockouts by environment artists fed level design (same snippet). Modules vs set pieces, HLOD: [gap].
- Assassin's Creed: the only hard source is an artist's thread on the Syndicate Industrial Architecture kit: "hundreds of modules", numerous unique buildings, roof modules work like wall modules and connect to any wall top via a connection module, duplicated to any size (https://polycount.com/discussion/comment/2386999/, via search snippet; fetch 403). Unity: about a quarter of buildings playable (secondary: https://www.engadget.com/2014/10/06/ubisoft-assassins-creed-paris/ ). Distance/HLOD: [gap].
- Inferred pattern across the three (not sourced): hero buildings hand-modelled as set pieces, background rows from kit + roof connection pieces, far view by merged proxy meshes.
- Copy: the roof "connection module" idea: a separate piece between wall top and roof so the roof never needs to know the wall style.

## 8. CityEngine CGA shape grammar and straight-skeleton roofs

Sources: Müller, Wonka, Haegler, Ulmer, Van Gool, "Procedural Modeling of Buildings" (SIGGRAPH 2006) https://course.ccs.neu.edu/cs5150f13/readings/muller_buildings.pdf (listed by search, text not fetched), https://history.siggraph.org/?p=113547 ; Held & Palfrader, weighted straight skeletons https://ar5iv.labs.arxiv.org/html/1604.03362 ; CityEngine CGA reference pages 404 when fetched.

- CGA (from search summaries of the paper): start from a manually designed mass model; production rules iteratively add detail; geometry can be placed on polygons of any orientation including roof surfaces; split rules subdivide facades into floors and tiles. Variety by stochastic rules. [Split syntax and repeat semantics are known to me from the paper's title and abstract only; not verified here.]
- Straight skeleton (Held & Palfrader): ordinary skeleton roofs are "limited to hip roofs and, with some postprocessing, gable roofs", ridges run parallel to long footprint edges. Additive weights let each wall start sloping at its own height and yield gables with ridge perpendicular to a long edge without postprocessing; large weights leave a vertical wall (a gable end). Multiplicative weights set slope per edge. Cost O(n^2 log n) general, O(n log n) monotone. Flat tops by stopping early.
- Practical alternative: partition the footprint first (straight skeleton or greedy rectangles), then give each part a roof primitive (ShellMaker, https://arxiv.org/pdf/2606.31680 via search snippet, not read).
- Overhang by offsetting the footprint before computing the skeleton: [inferred].
- Copy: a weighted-skeleton or a rectangle-decomposition roof for non-rectangular unions (L, T, courtyard); gable via additive weights. For union-of-16-unit-squares footprints, rectangle decomposition plus valleys is easy and predictable.

## 9. Unreal PCG and third-party generators

Sources (search lists only): https://forums.unrealengine.com/t/community-tutorial-ue5-pcg-modular-building-tutorial-procedural-content-generation/2679812 ; https://forums.unrealengine.com/t/josuemota-procedural-roof-generator/2733288 ; https://forums.unrealengine.com/t/yazan-hanna-building-generator/2667208

- Epic has no official PCG building generator documentation that I found; community tools use a data asset naming the modular meshes, footprint shapes (rectangle, L, U, O, cylinder) and a roof generator that picks flat, hip or gable from a footprint.
- Lesson [inferred]: the shape list (rect, L, U, O) is the real footprint vocabulary; arbitrary footprints are not attempted.

---

## Comparison table

| Source | Module / grid | Corners and joints | Roofs | Neighbours | Variety | Distance | Other styles |
|---|---|---|---|---|---|---|---|
| Skyrim kits | 512/256 multiples, footprint inside cell | 2/3/4-way pieces, symmetric corners, de-twist | n/a (interiors) | n/a | variants by suffix, hero pieces, props carry identity | not covered | separate kit per place |
| Fortnite/Epic | 512 x 384 x 24 wall, 512 roof | pieces stay in grid space | 512 roof tiles, overhang as separate trim | n/a | tiling materials | LOD3 vertex caps; HLOD proxies | roof corners inner/outer |
| Houdini Labs | named modules, target width | per floor left/right corner modules | other node | n/a | weights, priority, `*` variants, overrides | n/a | any module set |
| Townscaper | square tile on skewed quad grid | corner-based (dual grid), WFC fit | tile types [inferred] | merged by grid | decor pass, priorities, about 500 tiles | none | reskin by new tile set |
| Manor Lords | pre-made houses per plot | n/a | n/a | free plots | level models, extensions | [gap] | castle modules (secondary) |
| Tiny Glade | procedural per element | [gap] | footprint-driven, towers | [gap] | windows drive frame | [gap] | one generator, many looks |
| KCD / W3 / AC | [gap] | [gap] | AC: roof connection module | [gap] | kit + hero | [gap] | [gap] |
| CGA / skeleton | split rules on a mass model | rule order | skeleton, weighted for gables | per mass | stochastic rules | CGA LOD [gap] | rule sets |

---

## Recommendations for our kit

1. Module size: confirm 4 and 2 (and 16 = four 4-bays). Everyone ties pieces to powers-of-two multiples of one footprint (Skyrim 512/256, Epic 512). Add a 1-unit and a 0.5-unit adjustable "slip" only inside the plain panel (our existing residual panel); keep all authored parts at 4, 2 and 8. Sources: sections 1, 2. Check 4.15 wall vs 4.6 storey step: fix floor and wall thickness up front (Skyrim: predetermined floor thickness avoids z-fighting).
2. Corner strategy: keep "one owner per shared post", and define corner ownership by the room corner (a 2x2 vertex), not by a wall run. Select corner post type from the four surrounding rooms (outside, inside, T, cross, along-wall): five cases, like Townscaper's corner-based tiles and Skyrim's 2/3/4-way pieces. Symmetric legs (Skyrim). Sections 1, 4.
3. Pattern string per storey run: write each run as `[corner]<bay>[corner]` with openings pinned first (Houdini Labs `<>`, `[]`, weights, priority, override list). Gives designers a hand override for the Pony and similar. Section 3.
4. Windows and doors as a pass over a plain wall: let the opening decide frame, brace and infill (Tiny Glade windows drive the half-timber pattern; Townscaper cuts windows with a stencil). Our reveal and recess requirement still wants real geometry for the closest LOD, stencil/decal only at distance [inferred]. Sections 4, 6.
5. Roof method: do not rely on an unweighted straight skeleton. Use rectangle decomposition of the building's room union, one gable/hip/shed per rectangle, valleys where they meet; ridge direction chosen per rectangle; the weighted skeleton is the research option if irregular shapes appear (it gives gables with perpendicular ridges). Authored edge parts (eaves, verge, ridge, valley, hip) stay. Overhang as separate trim (Epic). Add a roof "connection piece" between top plate and roof (AC Syndicate). Sections 2, 7, 8.
6. Jetty and infill variation: model the jetty as a separate floor-beam piece with bracket, projecting the upper storey by a fixed step (for example 1 unit), never moving the cell line (matches "A projecting sill must never push the next wall sideways"). Variation: weighted variant lists per module (infill plaster, brick, planks, herringbone) with stable per-building seed; vary rarely at silhouette, often at paint and shutters (Skyrim: props and detail repeat noticed first; Houdini weights). Hero pieces for porches and carved gables only. Sections 1, 3.
7. Distance detail: define the whole building as one cluster; at range replace it with one merged proxy mesh with an atlas, then a coloured block (Unreal HLOD proxies; hand-defined clusters). Keep roof, chimney, entrance and large braces in the proxy (already in the plan). Use per-class vertex caps like Fortnite LOD3 values. Section 2.
8. Castle, tower and elven reuse: the same data contract (building, storeys, runs, patterns, corners, roof plan) with a style table of module names (Houdini `Base_Name*Variation`). Round tower: a separate footprint kind (arc segments) with its own corner-less wall module and a cone roof; palisade: a one-storey run with no roof; do not fake round plans with squares. Castle battlements as a roof kind (Tiny Glade: flat roof framed by railings or battlements, https://80.lv/articles/tiny-glade-s-windows-roofs-get-updated-ahead-of-the-upcoming-launch). Section 3, 6.
9. Process, adopted from Skyrim: graybox pieces first, one fully finished bay before variants, stress-test loop (our missing-corner inn loop), helper markers for snap points and openings, resist kit bloat. Section 1.
10. Not worth copying: free-form wall vertices (Tiny Glade), irregular quad grids (Townscaper), free plots (Manor Lords). All depend on giving up our fixed 16-unit room, which the map fixes.

## The five most important lessons

1. Everything is built on footprint discipline: every piece stays inside one cell, thickness and floor fixed first (Skyrim, Epic).
2. Corner pieces are selected from the corner's neighbourhood, not by the wall (Townscaper, Skyrim, Houdini). Treat the room corner as the owner.
3. Windows and decoration are a separate pass, and the opening decides the frame (Townscaper stencil, Tiny Glade, Houdini overrides).
4. Roofs: unweighted straight skeleton gives hips and misplaced ridges; rectangle decomposition or weighted skeleton plus separate trim for overhang is the practical route.
5. One building = one cluster; far view is a merged proxy (Unreal HLOD), and flagship games (Manor Lords, per second-hand quote) fall back to pre-made variants when procedural fails.

## Honest limits

Manor Lords, Tiny Glade, KCD, Witcher 3 and Assassin's Creed gave no primary technical detail through search and fetch; their key information is in video talks (Stålberg IndieCade 2019, Niepokolczycki GDC 2017, Opara GDC 2018 https://www.ea.com/seed/news/seed-gdc-and-gtc-2018). A follow-up would need transcripts.
