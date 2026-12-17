# Distance dial and landscape camera: map

Spec: [spec.md](spec.md). Evidence: [img/](img/), [poc/README.md](poc/README.md). Code: [code-facts.md](code-facts.md),
[inventory.md](inventory.md), [ground-cover-pieces.md](ground-cover-pieces.md).

## Tickets
| ID | What | Type | Depends on |
|---|---|---|---|
| FEAT.291 | Low third-person outdoor view (the landscape view) | task | - |
| FEAT.292 | Camera-relative WASD in that view | grilling, task | FEAT.291 |
| FEAT.293 | Third person indoors: lid and near-wall cutaway | research, prototype | FEAT.291 |
| FEAT.294 | The dial and room trees by rank | prototype, task | - |
| FEAT.303 | Active area (8-unit disc on the road; indoors 90% of the room); placement rules and forest density rebuilt | task | FEAT.294 |
| FEAT.295 | Filler trees and canopy on the dial; hand-over to the distant map | task | FEAT.294, FEAT.303 |
| FEAT.296 | Hedges, walls, rock lines lower with distance | task | FEAT.294 |
| FEAT.297 | Buildings at 0.8, far shrink; landmarks hold | task | FEAT.294, FEAT.271 |
| FEAT.298 | Ground cover by rank; finer near ground | task (land cover track) | FEAT.294 |
| FEAT.299 | Figures, mobs, loot readable; labels by importance | task | FEAT.294 |
| FEAT.300 | Load budget, cheap far tree, size rules at the near value | task | FEAT.294 |

Frontier (can start now): FEAT.291 and FEAT.294 (independent of each other); FEAT.298 step 1 (finer near ground);
FEAT.297 part 1 (buildings at 0.8) once its table of building kinds exists.

## Order
1. FEAT.291 (the sure gain) and FEAT.294's spike, in parallel if two agents are free.
2. FEAT.294's build; FEAT.300's baseline numbers with it.
3. FEAT.303 (the active area and denser forests), then FEAT.295, then FEAT.296 and FEAT.297; FEAT.298 step 2 on the
   land cover track.
4. FEAT.292, FEAT.293, FEAT.299 as they fit.
Tickets after FEAT.294 are to be refined from what its spike decides (mechanism, curve numbers): reread them then.

## Decisions so far
- 2026-11-16, the user: no 160-unit grid, no global shrink, no second drawing of a room. Rooms, land, roads, water,
  bridges, ships and gates never change.
- 2026-11-16, the user: the low view "needs to be added to the game, possibly even as default or main mode".
- 2026-11-16, the user: one dial; each kind of thing reacts in its own way; the playable area is the near end of the dial
  (a controller, like a miniature); hedges and rock lines are area objects too.
- 2026-11-16, the user: the dial follows distance from the figure ("lets try your approach"), plus zoom.
- 2026-11-16, the user: buildings about 0.8 of the room already near; entrances and towers keep more size far away.
- 2026-11-16, the user: the land cover track takes the finer near ground layer now.
- FEAT.104's outdoor part (two layers, town symbols sized to the land, pointers) is replaced by this effort; its
  underground part (scale classes for halls and caverns) stands and is not covered here.

- 2026-11-16, the user: an active area per room, fixed against the figure: outdoors a disc 8 units across that follows the
  road, indoors about 90% of the room; forests cover the whole room, density a value of the forest and the zone (FEAT.303).
- FEAT.294's spike: the mechanism holds in both renderers; near Bree a forest room has about two trees of its own, so the
  visible gain needs FEAT.303 and FEAT.295.

## Fog
- Shimmer while the dial moves: only a frame sequence can tell (FEAT.294's spike).
- INSTANCE_CUSTOM and global uniforms in the Compatibility renderer.
- The camera's keep-out at low tilt (FEAT.291).
- Buildings entered on the world grid at 0.8 (FEAT.297).
- Great underground halls (Moria): the user: "We'll discuss later."
- Tokens for fountains and chests on a key press; fading figures: later.
