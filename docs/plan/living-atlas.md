# The living, hand-painted atlas

A road is a pair of worn tracks underfoot, a route between buildings from above, and a line connecting settlements across the country. The same road has to work at all three distances.

[Art direction](../adr/0373-a-living-hand-painted-atlas-changes-artistic-treatment-with-viewing-di.md) and [the place process](../adr/0374-zones-and-places-get-proofread-art-briefs-and-repeated-looksmaxing-rou.md) are accepted. The techniques below are candidates for the [advanced graphics epic](../tasks/backlog/features/FEAT.624.md).

## What should survive the journey out?

| Subject | At the traveller’s side | Over the neighbourhood | Surveying the region |
|---|---|---|---|
| A road | Rut rims, grass in the crown, patches of damp stone | A clear curve or junction between buildings | A continuous route with the right crossings |
| A wood | Backlit leaves, trunks, roots and gaps | Clumps of crowns, glades and paths | A single identifiable boundary with breaks at clearings |
| An inn | Sign, threshold, wood grain and window light | The entrance, roof, yard and fountain form one place | The settlement and the route into it |
| A mountain | Fractures, scree, lichen and a sheltered way | Ridges, ravines and passes | A readable watershed and skyline |
| The traveller | Face, clothing and local light | A clear silhouette with companions visible | A readable position on a known route |

Use muted earth colours, natural outlines and deliberately painted highlights. A bell tower can be sharp against a soft canopy. A hundred roofs need quieter seams so that one tower still matters. Avoid a full-screen brush filter that softens the traveller, text and distant paths together.

## Open world trial

After the first Pony film the user suggested a [later transition in the main world only](../adr/0376-try-the-atlas-beyond-the-aerial-view-in-the-open-world.md). The three scales describe what a player should be able to read. A camera high above the roofs can still show a fully modelled town.

Use the western approach to Bree, room 117097 on the Old East Road, as the positive case. Start by the gate. Keep the Greenway junction in view and climb through the client’s Nearby framing (camera size 340). Keep the 3D world there: the atlas colours start at 250 and stand at 17 % at Nearby. From there on gradually simplify fine contrast and introduce ink and painted colour as the roads link distant places. Use effective view size rather than tilt or camera height above sea level.

Use the square outside the Pony, room 117078 in the Bree instance, as a negative control. Even past the same zoom the atlas weight should remain zero. Test a tall interior, a cave, a miniature, a steep overhead tilt at fixed size, a restored distant zoom and a fast return through the gate. Verify that neither the previous frame’s blend nor the lettering follows the player into an instance. Keep the normal game labels and discovery rules authoritative.

### Drawing the region from rooms

The Old East Road film is an offline treatment of game footage. Its camera log first permits cartography at 12.3 seconds (view size over 460) and reaches the full effect at 17.3 seconds (1500). The game’s Nearby command uses 340. The game’s own blend starts earlier, at 250, and is full at 800. Treat all trial sizes as adjustable. The plain view and dial remain useful within instances.

- **Roads and trails.** Take known road arms and visible connections. Distinguish the Old East Road and Greenway from finer broken trails. Preserve junctions, bridges, gaps and changes of destination. Ease bends along chains so a route remains readable without tracing every right angle of the room grid. Reject shortcuts that cross a barrier.
- **Rivers and wetland.** Preserve the water surface and flow. Draw the Brandywine as a continuous channel. A mesh of short crossings in the Midgewaters should coalesce into wetland. Rendering every connection individually produced a blue lattice in the first test.
- **Woods, plains and hills.** Combine nearby terrain evidence in the world plane. Emphasise contiguous crowns, fields and relief, fading back to the wider landscape as evidence thins. Leave breaks for actual openings. Keep colour and surface variation through the transition.
- **Settlements.** Read the known world landmark. The study distinguishes Bree, Hobbiton, the ruins of Fornost and Weathertop with small original marks. A production version needs reusable landmark kinds, scale-based grouping and label collision checks. Never infer undiscovered places or exits from nearby roads.

The survey still shows some abrupt changes where dense room coverage ends. Test continuity across those edges, registration during rotation and the effect of rediscovering a road. Use the same camera and light for each comparison. Retain the source terrain, a colour-only version and the version driven by rooms.

## Keeping the atlas in 3D

[Height is required](../adr/0377-the-atlas-keeps-the-height-of-the-3d-world.md). The following is an implementation proposal. Start with one change that can be judged in the live renderer. From the Old East Road, let the ground colour and broad terrain shading change as the player pulls out. Keep the 3D camera, terrain rings, water surfaces, buildings, shadows, depth buffer and selection in place.

1. **Drive one blend from the visible view size.** In `CameraController` use `OrbitRig.seen_size()` so a cliff pushing the eye forward also reduces the effect. It eases between the logarithms of 250 and 800 (`ATLAS_BEGIN` and `ATLAS_FULL`), so Nearby (340) carries 17 % of the effect. The first trial used 460 and 1500 and left Nearby ordinary. Use a separate amount from the zone overlay (`area_amount` also governs interaction). The trial control is **Atlas · Off / Auto**. Start off. Auto should explain when the treatment appears and show measured cost once available.
2. **Verify the frame first.** In `map_explorer.gd` require a loaded, known current room whose resolved frame and active window both agree on `MapLayout.WORLD`. An unknown frame can look like the world by default. Force zero on missing data, transfers, first person and every instance. Recompute on return, even at unchanged zoom. Send changes to `WorldTerrain` only when needed.
3. **Paint the existing surface.** Use the shared `world_terrain_sampled_body.gdshaderinc` colour path after `land_baked` and before `land_marks` and `land_light`. Start with road and river coverage, marsh, existing land colours and the broad slope normal. Preserve dark greens, warm open ground and cool water. Reduce fine glints and emphasise the light and shade of the actual slopes. Keep a readable balance in Natural and Map lighting. Do not mix every pixel towards cream. Leave displacement in `land_vertex.gdshaderinc`, the shared height field and the depth path untouched.
4. **Inspect what survives downsampling.** Trace the junction, woods and river bends at full zoom. If a route vanishes or a trail merges into a road, recover the distinction from discovered connections. Cache strokes in world coordinates by visible tile and discovery revision. Clip to known edges, project on the surface and keep crossings on their decks. Group tree crowns and settlement shapes from visible terrain and landmarks. Use existing place label selection. Avoid scanning every room each frame or painting screen coordinates from the film.
5. **Measure before adding more.** Start without another terrain sampler, render target or bake. Respect the [16-input limit](../adr/archive/0293-no-shader-over-16-texture-inputs-on-any-renderer.md). Compare warmed off, auto, off runs at the same resolution and poses on Forward+, Mobile and Compatibility. Report median and p95 GPU times, draw calls, memory and tile stalls. Compare near and instance costs too. Keep Off available and defer additional layers if they cause hitches.

### Proof of height and continuity

- Check the zoom function at both ends, between them and on reversal. Exercise an obstructed camera, unresolved frame, the world to Bree transition and the return. Check an undiscovered route before and after discovery. Confirm ordinary zone hover, clicks and labels still work.
- At the same pose, force zero, half and full treatment in the comparison harness. Compare terrain depth and picks on a synthetic ridge, pass and valley. Trace a road up one slope, out of sight and back into view as the camera turns. Watch for drift at tile edges. If both versions lose a ridge at coarse detail, investigate terrain sampling separately.
- Use [Rivendell from the High Moors](rivendell-art.md) as the hard case. Inspect from above and obliquely. The spur must still hide the far bank where the sightline crosses it. Preserve the two river drops. Compare existing problems in the ordinary view before attributing them to the atlas. Disable the effect inside Rivendell.

## First live terrain trial

[FEAT.626, optional atlas terrain](../tasks/backlog/features/FEAT.626.md) landed in 51c0166d09. Choose **Settings → Graphics → Terrain & water → Atlas → Auto**. Off is the default. The material blends over view sizes 250–800, 17 % at Nearby (340); the first trial, 51c0166d09, blended over 460–1500. The newer sizes and colours are on the branch of FEAT.626 and had not landed on 2026-12-23. It uses existing baked colour, road and water coverage, marsh and slope. Green grouping is a colour cue. Water reads as marsh only near drawn marsh; rivers, lakes and the sea stay blue. Route classification, discovery-aware symbols and grouped canopies remain future work.

On 2026-12-15 the off-screen Forward+ capture used f2f3a2fc2f, the shipped world, 1280 × 800 at full scale, clear daylight and the actual Graphics picker. The evidence folder is `<storage>/visuals-poc/atlas626/world1/`. The driver in the parent folder is `atlas.gd`. Each sample waited 48 frames then recorded 64 viewport GPU times. The numbers describe this run. They exclude the initial world load and are unsuitable for predicting frame rates on other machines.

| Pose | Images in capture order | GPU median / p95 (ms) |
|---|---|---|
| Old East Road 117097, 1700 | `before.png` (Off), `paint.png` (Auto), `after.png` (Off) | 19.54 / 21.75 → 19.56 / 20.81 → 19.30 / 20.23 |
| Massive Spur 7058, 1550, oblique | `ridge-before.png` (Off), `ridge-after.png` (Auto) | 18.25 / 20.09 → 19.43 / 27.12 |

In this first trial (460–1500) all eight terrain materials received zero at 340, about 0.60 at 900 and one at 1700. With Auto at 1700, loading the Pony Square in Bree (117078) cleared the blend and returning to 117097 restored it. This exercised actual frame changes via room jumps. A walk through the gate, matched depth and pick samples, Map lighting, Mobile and Compatibility still need checks. Shader compilation succeeded. The capture reported 16 ObjectDB instances at shutdown. The Old East Road cost is close to the variation between baselines. Repeat the ridge comparison in reverse before assigning its slower tail to the effect.

The mountains keep their silhouette, the Bruinen stands out and the junction at Bree is easier to trace. The ochre makes short broken strokes and grid bends obvious. Square patches of colour appear in both views, especially on the way north to Fornost. Inspect the boundary between local and regional coverage at a fixed pose before adding more contrast. Dark specks around both towns occur even with Atlas off. Compare [FIX.586, distant black specks](../tasks/backlog/fixes/FIX.586.md). Diagnose the source in the ordinary view before changing the palette again.

## First renderer experiment

Start outside Bree at 117097. Keep the existing figure-relative distance dial, zoom, discovery checks, collision and camera (ADRs 0069, 0011 and 0114). Save the same camera path for an outward and return journey. Establish the baseline with the normal HUD.

1. **Simplify the ground.** At the point where individual stones can no longer be distinguished, let fine joint contrast and tiny normal highlights recede into the mean surface colour. Retain the width and direction of the actual road. Use screen footprint for filtering and the existing distance dial for composition.
2. **Group the foliage.** Keep the silhouette of the hedge continuous. Fade individual stems and replace lost tonal coverage with broad variation in the existing canopy or ground treatment. Keep gaps at gates and paths. Compare with the ground change switched off.
3. **Carry the identity.** Hold the value contrast between roof, hedge and hill longer than internal texture contrast. A gate should remain legible as a break in the hedge. Avoid brightening a secret entrance.
4. **Blend through the middle.** Move and rotate slowly, stop at each transition, then reverse direction. Inspect shimmering leaves, bright bands that follow the camera, momentary double trees, sudden darkening and colour changes at streamed tile edges.

Start with existing material inputs. Compare image stability, GPU frame time, draw calls, peak memory and load hitches at equal resolution. Keep the change only if a player can follow both routes through the junction and still recognise the same landmark on the way back. Test an Old Forest path and a cutaway hall before applying a rule everywhere.

## How a place earns its detail

Use the [Bree zone](bree-art.md) and [Prancing Pony](prancing-pony-art.md) as the first pair. Every new brief should name its boundary, sources, defining forms, materials, light, movement, exceptions, things to leave out, and what remains at each distance. Link the local decisions and unresolved findings.

| Round | Deliverable | Proofread or inspect |
|---|---|---|
| Read | A route through every room, level and approach, with room IDs, relevant player reports and decisions | Check directions, terms, hidden information, scale and contradictions. Separate permanent fixtures from transient occupants |
| Shape | The roofline, silhouette, terrain and real entrances | Walk in and back out. Rotate. Every room and doorway must still have a reason and a destination |
| Light and surface | A small material palette, light sources and worn edges | Compare daylight, dusk, rain and interiors. Check low settings and the view through a cutaway |
| Occupation | A few groups of related objects and traces of use | Every addition has evidence or a labelled proposal. Preserve standing space and movement. Remove repetition |
| Distance | A continuous approach and withdrawal | Check the landmark at all scales, with the player and normal HUD visible |
| Player pass | A short walk with people who know the place | Ask what feels missing, what is in the way and what they recognised first. Capture the exact room and view, retain their wording, check against the text and show the result back |

Repeat the smallest round that addresses each finding. Keep the zone brief for shared rules, local exceptions in the location brief and accepted changes in linked ADRs. Use the existing looksmaxing procedure for studies and the project’s findings pipeline for player reports. A player can suggest a detail without having to edit the map or understand rendering.
