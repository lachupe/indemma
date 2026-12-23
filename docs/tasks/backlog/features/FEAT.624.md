---
id: "FEAT.624"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "Approve the atlas across distances, proofread place briefs and the measured whole-room results."}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "Compare the Bree route, room evidence and control states"
deep_check: "Inspect a continuous zoom in town, open land, forest and interior with HUD, renderer fallbacks and frame costs"
---

# FEAT.624 — Advanced graphics epic — a readable, hand-painted world from street to atlas
## Goal and scope

The user, 2026-12-15, Advanced Graphics: “Do we have a graphics track? Write down all findings, May be just as an epic yet, but with enough detail.” Follow-up: “My bad. I wrote 1, but ment to say 2. Lightining and shadows” and “But you can start with 1 then 2”.

Extend the [Improving visuals track](../../../plan/visuals-track.md). Start with FEAT.625 (lighting and shadows). The user endorsed the [living atlas and progressive distance treatment](../../../adr/0373-a-living-hand-painted-atlas-changes-artistic-treatment-with-viewing-di.md) and [proofread zone and place briefs with player feedback](../../../adr/0374-zones-and-places-get-proofread-art-briefs-and-repeated-looksmaxing-rou.md) on 2026-12-15. The [first Bree and Pony composition](../../../adr/0375-bree-reads-through-hill-hedge-and-road-the-pony-through-its-five-rooms.md), algorithms and priorities remain proposals. See the [techniques](../../../plan/graphics-techniques.md). Keep the existing renderer and use room evidence to give places distinct identities. Preserve muted earthy art (ADR 0012), detailed painted surfaces (0077), organic outlines (0003), visible occupants, exits and readable survey views (0114). Respect old hardware (0292, 0298) and the shader input ceiling (0293). No new world bake or asset purchase is part of this record.

## Findings and experiments

The December 13–14 experiments under `<storage>/visuals-poc/` precede full acceptance. Compare `before` with `after-tuned` at fixed framing. Use `612houses-v2` for the inn across times of day, `612rt-v2` for the rainy street, and `610-v2` for the halls, cave and campfire. Verify again after the deferred placement bake. FEAT.609 (atmosphere), FEAT.610 (lamps and windows), FEAT.611 (materials), FEAT.612 (town architecture), FEAT.613 (ground) and FEAT.614 (framing) are the baseline.

1. **Scene hierarchy and composition.** In daylight the paving has stronger contrast than the inn. Repeated roof bands, fences and square road transitions expose the grid. Design a focal silhouette, clear traversable negative space and supporting clusters at the edges. Judge at gameplay scale, rotated and with foreground walls fading. Keep the true doors, directions, hidden information and player readable.
2. **Lighting and shadows, first implementation.** Unify FEAT.373 (bounce trial) and the atmosphere pass. Separate sunlight, contact shade, wet reflections and bounced light. Compare direct light alone, SSAO, SSIL and SDFGI separately and combined. Check faded roofs still blocking bounce, light leaks through thin walls, blue stone, dark wedges, moving shadows, cave entrances and night visibility. Use the best dynamic result as reference. Trial a compact precomputed sky visibility and enclosure field on static geometry, with local occlusion under eaves, walls and props. Combine with changing sky, sun and lamps at runtime. Measure storage, invalidation, seams across loaded areas, memory, GPU cost and moving-object contact. Keep a cheap fallback. Require a separate scoped bake decision for this trial.
3. **Light as a guide.** The rainy street shows good reflected lamp pools. Inn windows read as evenly lit while the threshold recedes. Group windows by use, vary brightness by floor, leave some dark, add restrained spill at doors and under signs. Test warm indoor light against cool exterior fill, smoke and subtle hearth movement. Limit overlapping lights and preserve gameplay darkness and actual carried light.
4. **Materials and grounding.** Different kits disagree on detail scale, brightness and edge wear. The palette shader estimates part of the response from brightness and noise. Match texture density before increasing resolution. Calibrate albedo, normals, roughness and occlusion for worn oak, fresh wood, chalky limestone, granite, directional slate, fibrous thatch, oxidised iron, limewash and earth. Use exposure, slope, shelter, runoff and traffic for moss, splashes, soot, rubbed edges, snow and thresholds. Blend bases into terrain and compare dry, wet and snowy views. Keep relief selective and respect sampler limits.
5. **Ground at five scales.** Connect regional geology and soil, patches of vegetation and erosion, routes and drainage, object contacts and leaf litter, then surface relief. Vary wheel tracks, crowns, wet hollows, worn footpaths, verges, curbs and junction widths according to travel. Respect the flat white gravel described south of the inn, country fieldstones (0076) and urban setts. Check tile boundaries, oblique reflections, the transition to distant terrain and aliasing in motion.
6. **Evidence of daily life.** The inn square is a travel hub. Make its painted sign hanging from a street lamp, large flowing grey fountain and inviting northern door legible. Test wet splash marks, hitching wear, sacks by a cart, sheltered firewood and tracks to the stable where supported. Prefer purposeful clusters with placement provenance. Keep paths and sight lines clear. Secondary motion candidates include a swinging sign, smoke, moving foliage, translucent leaves and fountain spray.
7. **Regional art and zoom.** Aim for an illustrated atlas. Close views emphasise materials and light. Middle distance groups foliage and simplifies noisy contrast around architecture. Survey views keep recognisable ridges, roads, settlements and waterways while haze and fine noise recede. Blend continuously and check for popping. Try region-specific values and colour before adding filters. Shire honey timber and cultivated greens, Bree cream plaster and ochre mud, Old Forest deep olive and shafts of light, Barrow-downs pale stone and thin mist, Rivendell silver stone and clear water, Blue Mountains blue granite and bronze, Moria scale and distant light, Angmar dirty snow and iron, Mordor volcanic brown and sparse embers.
8. **Image stability.** Inspect moving camera footage for stipple on fades and shadows, shimmering grass, joints and distant branches. Compare anti-aliasing, coverage and distance filtering for ghosting, GPU cost and readability. Defer cinematic blur, ray tracing and broad post-processing until the fundamentals are demonstrated. Test local mist and shafts only where they help navigation.

## Acceptance

- Compare current baseline, lighting, materials, contacts, composition and artistic distance treatment incrementally. Same camera, weather, time, renderer and scale. Label any concept artwork separately. Show day, damp dusk, night, orbit and survey. Check the whole room, travel between rooms and the normal HUD.
- Use Bree square 117078, street 117089 and countryside 117097, plus an Old Forest canopy, Blue Mountains interior and cave threshold. Record additional room IDs and camera settings with each study. Confirm the player, occupants and routes remain visible, including low settings.
- Check the [zone](../../../plan/bree-art.md) and [place](../../../plan/prancing-pony-art.md) briefs against the room text, then record each focused round, the player findings and the resulting decisions.
- Give each implemented slice its own record, measured frame and memory costs, fallback and visual verdict. A proposal alone cannot close the epic.

## Validation

Capture rooms: 117078, 117089, 117097

Run graphics_settings_smoke and lighting_smoke for lighting changes. Record paired warmed GPU timings, slow frames and peak memory on matched routes. Separate off-screen frame caps and loading from GPU time. Validate Forward+, Mobile and Compatibility. Keep direct comparisons with the accepted baseline.

## Decisions and evidence

Proposed effort split for planning only — 25% lighting, 20% each materials, ground and composition, 10% regional and distance treatment, 5% other effects. Revisit after comparisons. The first implementation addresses the controls and actual lighting state together.

The first film showed the Pony inside Bree’s local frame. On 2026-12-15 the user suggested moving the transition beyond bird’s-eye height and limiting it to the big world. [Proposal 0376](../../../adr/0376-try-the-atlas-beyond-the-aerial-view-in-the-open-world.md) and the [open world trial](../../../plan/living-atlas.md#open-world-trial) distinguish the western approach from the town instance. Check the same high zoom in both frames and on entry and exit. Experimental films do not establish game performance or approve thresholds.

The user requires [real height throughout the blend](../../../adr/0377-the-atlas-keeps-the-height-of-the-3d-world.md). The [live renderer plan](../../../plan/living-atlas.md#keeping-the-atlas-in-3d) starts with terrain shading on the existing mesh. Use the [Rivendell exterior brief](../../../plan/rivendell-art.md) and MAPEDIT.1367 (bridge and obscured house) to check relief in profile. The reference informs composition. It does not authorise a terrain edit.

## Handoff / resume

Updated 2026-12-15 Europe/Berlin. Open epic. FEAT.625 (lighting and shadows) landed in 9723e267bf, awaiting verification. The second film starts at 117097 in the main world. See `<storage>/visuals-poc/old-east-road-dec15/Study.md` and [drawing the region from rooms](../../../plan/living-atlas.md#drawing-the-region-from-rooms). The user wants more detail and colour with little paper or ink. The prototype checked the calculated blend in the world and the Pony’s local frame. It did not walk a character through the portal or install a live renderer. Check registration, local transitions, discovery and GPU cost before a gameplay decision.

## Direction of the near view: realistic (the user, 2026-12-21)

Asked whether the world should look hand-painted and slightly stylised or as realistic as we can get it (recommendation given: hand-painted), the user: 'Oh, well. I am not an artist. I guess I aready went for the more realistic look, for good or for the worse.' So near and at play distance: believable materials, light and scale. The endorsed painted atlas for far zoom (ADR 0373) was not part of the question and stands. Order after FEAT.712 (daylight) and FIX.1346 (crown dots): one physical colour and brightness range per material, water and river edges, lamp shadows and baked sky light.

## The look in the user's words (2026-12-21)

The user on the player and tree models: 'Well, take a look at our player models, our tree models. What are they? Again, I like how they look. Not photorealistic, muted, not really fantasy. But close to reality. Am i wrong?' Seen on their pictures: the player bodies are realistic in proportion, face and cloth, muted and worn; the trees share the colours and believable shapes, with larger, flatter leaves. So the target for light, materials, houses and ground is the player models. ADR 0077's wording 'stylised, hand-painted, not photoreal' is the coordinator's; the user's quoted words there are only about low-poly.

## The user's order, 2026-12-23

Asked whether to revisit the original eight ideas, with the suggestion: finish the Bree street, then evening together with idea 3 (light as a guide), then materials (4), then daily life (6), the atlas (7) last, and one small set of Bree pictures (street, square, oak crossing, by day and at dusk) once package bake2 and the ground tests are through. The user: 'Sounds good. 3, 4, 5, 6 sounds great! 7 - i tested it, but did not notice much effect, to be honest. Shall we ramp it up a big? Distance where it starts to apply lower and effect stronger?' So that one set of pictures is allowed; idea 7 goes on in FEAT.626.
