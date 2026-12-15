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
