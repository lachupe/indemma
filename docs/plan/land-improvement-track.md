---
status: current
checked: 2026-12-21
---
# Land improvement

The user, 2026-12-20, “Land and grass”, “Why don't we have grass and landscape like this? :(”, then “Refine this, add additional track for Land improvement” and “You refine, deepseek implements.”

Start with a playable Shire prototype. Judge how one piece of farmland reads as the camera moves from the grass to the horizon. Keep the two original user attachments under `keep/references/land-improvement-2026-12-20/` as private visual references. Use original Indemma art. The buildings, map overlay and exact layout in the pictures are outside this work.

## Current direction · 2026-12-21

A player should recognise the same rolling farmland from the grass at their feet, the bend in the road and the high view. The route back should make sense. Preserve access, plot boundaries and the terrain the character actually walks on.

The user brought wheat and shrubs forward after three meadow passes, then requested all six vegetation commits in the release even after testing. [FEAT.704 release vegetation](../tasks/backlog/features/FEAT.704.md) at 5db442f6d2 passed 8 Godot suites and 17 Python modules and entered win1300-1221. The user liked the prototype wheat comparison. Package integration and the final player view remain separate checks. [FIX.1319 unloaded door clearance](../tasks/backlog/fixes/FIX.1319.md) at 9143982ec8 passed independent review, 8 Godot suites and 17 Python modules. The coordinator accepted it after the package. Codex will verify the release views on clearance and return to FEAT.699 hill and road. DeepSeek implements corrections.

Apply [the track check](../adr/0448-track-the-player-outcome-from-discussion-through-review.md) and [settlement relationships](../adr/0449-settlement-studies-prove-relationships-across-views.md). Trace the actual connected route from the room exits before treating individual camera positions as a walk. Compare the source and baked height profiles with the game in both directions. Keep the same framing for comparisons.

| Relationship | Evidence and owner | Next proof |
|---|---|---|
| Meadow blades give way to the same patches on the slope | Observed in prototype stills for FEAT.698 meadow. CoverSettle and the ground shader share the transition. Some distant areas look flat. | Pull back over 2226 at fixed bearing, then return. Check bare rings, sudden changes and travel cost. Orbit size is a zoom setting. |
| The hill carries a continuous, usable road | Unverified for FEAT.699 hill and road. ReliefHeight and the road seating code must agree. | Approach 2232 from both flanks, inspect the crest in section, check feet and picking, then look back. |
| Low wheat, a clear crossing and planted edges coexist | Observed at 2234 on the prototype for FEAT.700 farmland. CoverPlan and CoverClutter use ActiveArea. Loaded and unloaded door tests agree. The full-detail lineup shows greener leaf tips but still angular cores. In-world shrub transitions and orchard groups need a check. | Cross both ways, check the door before and after the room loads and compare the plough, orchard and field. Reject placeholder meshes as evidence. |
| Road, crest and field groups remain legible above the valley | Unverified for FEAT.701 valley. The wide prototype still predates the new wheat. | Replay the approach, high view and return on the same build under sunlight and overcast. Compare timing and memory. |

The [shared wind proposal](../tasks/backlog/features/FEAT.505.md) remains linked for a separate weather-driven movement study. The user's question about it did not change the order of the land work.

## Three views of the same country

| Reference | Proposed test in the Shire near Michel Delving | What to look for |
|---|---|---|
| meadow.png | Look low across A Green Field (2226) towards the farms. | Fine short grass fills gaps between taller tufts. Warm seed heads catch the light. Soil and small flower accents break up the green where the readings allow them. The slope remains visible. |
| lane-valley.png, upper | Follow the gravel road around A Small Hill (2232), then look across the wheat in 2230, 2234 and 2239. | The road follows the slope. Grassy verges and uneven stalk tips soften the edge. Grain reads as a mass with a clear planted boundary. |
| lane-valley.png, lower | Pull back over the same hill and rotate across the orchard (2233), plough (2229) and fields. | The bend, ridge and field groups remain recognisable. Trees follow boundaries and leave long views open. Distant contrast eases without erasing routes. |

These are comparison sites chosen from the map seed. Confirm actual sightlines and save reproducible poses before edits. Use adjacent views if occluded. Never move a room or add a path for a picture.

## Topic acceptance

- Follow a continuous camera move through all three scales. No bare ring, sudden density step, floating cover or repeating room grid appears as individual blades fade. Ground colour and texture carry the same patches into the middle distance.
- Distinguish lush grass, standing grain, ploughed soil and the sparse wasteland (2240) at a glance. No wheat on the plough or blanket flowers. Keep strict plot boundaries and headlands under ADR 0067. Vary growth within those bounds. A change to plot ownership needs a separate decision.
- Keep one relief for walking, shading, picking and the atlas. Broad slopes respect held heights, stream beds, exits and building feet. No cosmetic displacement that leaves the player hovering.
- Keep open ways grassy and walled doors clear. Check Far Downs (2043) for the rejected square lanes and a walled doorway for the opposite failure. Preserve room words, exit visibility, discovery and map topology.
- Show a warm daylight view and recheck in overcast light. The route and fields must survive changes of light, zoom and atlas treatment. Preserve the existing renderer fallbacks.
- Compare matched before and after runs with the same build settings, route, time, camera, preset and hardware. Report frame time median and p95, peak memory, visible instances and settling during travel. Investigate regressions against the current performance track before expansion. Increasing every draw distance or density budget alone fails.
- Present matched pictures and costs to the user before wider rollout. A passing smoke test alone cannot establish visual quality.

## Boundaries and sequence

1. [Meadow (FEAT.698)](../tasks/backlog/features/FEAT.698.md)
2. [Relief and road (FEAT.699)](../tasks/backlog/features/FEAT.699.md)
3. [Farmland (FEAT.700)](../tasks/backlog/features/FEAT.700.md)
4. [Valley (FEAT.701)](../tasks/backlog/features/FEAT.701.md)

Start with the meadow and its transition into ground texture. Then check relief and road contact, field and vegetation grouping, and finally the full moving view with lighting and distance. Keep each change independently reviewable. DeepSeek implements in isolation. Codex refines and coordinates evidence. On 2026-12-20 the user agreed to DeepSeek V4.1 Flash with thinking through dsh. A fresh Codex reviewer checks the diff, tests, pictures and costs. DeepSeek addresses findings. Show the meadow to the user before expanding.

Use the existing ground and cover owners in [ground and ways](../current/ground-and-ways.md), CoverPlan, CoverClutter and ActiveArea. Respect ADRs 0017, 0065, 0067, 0069, 0211, 0373, 0377 and 0431. The [visuals track](visuals-track.md) retains global lighting (FEAT.625) and atlas treatment (FEAT.626). The [terrain improvements umbrella](../tasks/backlog/features/FEAT.354.md) retains general hill and water work. Keep city floors, new buildings, global scale changes and unrelated map corrections out of this prototype.

## Grass and flowers across the open land, carried over from FEAT.128

The Shire is the first place, not the whole request. The user, 2026-10-22: our plains and sparse forests are "quite lame"; after seeing the textured grass: "absolutely, more of that!"; and "yes" to adding grass and flower models across the open land. The user parked the work the same day ("Park number 4 for a while, make a TODO, write down a ticket").

The build of that time is void: its models came from the Quaternius kit and its zones from noise. Cover maps (FEAT.288, FEAT.289) and the meadow (FEAT.698) replace it. What stays open is the wider rollout after the Shire views are accepted.
