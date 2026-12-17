# Rivendell from the High Moors

Working exterior brief, 2026-12-15. [Advanced graphics](../tasks/backlog/features/FEAT.624.md) · [Bridge and hidden settlement report](../tasks/backlog/mapedits/MAPEDIT.1367.md) · [Living atlas](living-atlas.md#keeping-the-atlas-in-3d)

## Two views to keep together

The user supplied the valley reference in Advanced Graphics. The original is private, for visual study only, at `keep/art-references/rivendell/2026-12-15-valley.png`. The in-game comparison is the player's 2026-12-05 report from High Moors 7491 at `keep/finds/request-pictures/MAPEDIT.1367.webp`. It records the problem at the time. Reproduce the pose on the current build before editing.

In the reference, dark wooded shoulders overlap the valley on both sides. A gap in the skyline brings light down a rock face onto a small group of pale roofs and terraces. Water drops past the inhabited shelf into shadow. Even at thumbnail size the eye can travel from ridge to house to river. The house occupies little of the frame.

In the player capture, two continuous, similarly textured cliff faces leave a narrow vertical slit. A heavy arch dominates the opening. The house is difficult to separate from the left wall, the far end of the bridge appears unsupported and the upper water reads as a horizontal edge. Increasing cliff texture resolution would preserve that silhouette.

## What the rooms say

| Evidence | Implication for the exterior |
|---|---|
| [7058, Massive Spur](../../data/map/rooms/007.txt) distinguishes a “wide bowl-shaped valley” to the west from the gorge under the spur. Thin spray and a dark tree line frame the view. | Keep the pinch at the falls. Test opening the middle distance westwards around the house. Leave the foreground partly screened. |
| [8036, north bank](../../data/map/rooms/008.txt) places the house “atop the steep bank” east of the crossing, among gardens and smaller buildings. Pine forest lies north and west. | Make the ledge visible both above and below the house. Cluster tree crowns round the shelf and break them at the approach. |
| [8035, Gracefully Arched Bridge](../../data/map/rooms/008.txt) describes a single off-white span “without rail or kerb”. | Keep the span thin, with both ends visibly meeting ground. Verify from the opposite bank and below. A scaled arch can dominate the settlement. |
| [Falls and rapids](../../data/overlays/landmarks_hand.json), `LM.rivendell-falls` | Follow the Bruinen from 7135 over the fall at 7136 to 6969 and on to 6945. Keep the two drops distinct. Use the reference for scale and spray. It supplies no additional watercourses. |

The [valley decision](../adr/0171-rivendell-valley-from-the-lore-parts-first-instance-kept.md) keeps the composed exterior and the playable `space:rivendell-2` separate. Preserve the portals, discovery and the [house palette](../adr/0174-rivendell-house-kit-white-tile-roofs-and-pale-wood.md). The reference gives no new building layout or season. The [city order](../adr/0154-city-icons-order-fornost-tharbad-bree-rivendell.md) stands.

## A discrepancy to measure first

The 2026-12-15 world bake records eight outside entrances. Only 7492 north reserves the two exterior cells (386, −76) and (387, −76). The other seven are waymarks. At eight fine height samples per axis per cell that gives a 16 × 8 grid across the pair. The house footprint occupies part of one cell. Check the strip left for banks after water and footings, including continuity into surrounding terrain. Entrances alone give no extra sculpting area.

The [exterior composition](../../data/overlays/gems_hand.json) still sets `gem.rivendell-house` to level 14. Its original reasoning places it about 4 above the pool and 8 below the north rim. The [height statements](../../data/overlays/heights_hand.json) changed on 2026-12-01. In the checked height bake the north rim (119699) is now 30 and the pool room (6969) about 6. The same shelf is nominally **8 above the pool and 16 below the rim**. The high spur (7058) is 30.5. These are room floors and an authored shelf level, not measurements at the bridge ends. Do not copy the former offsets into a fix.

## Proposed passes

1. **Section and silhouette.** Revisit the report pose (heading 83.3°, down 17.3°, FOV 40°), 7492, the spur and the opposite bank. Inspect a cross-section through both bridge feet, the channel, ledge and rim. Verify the actual resolved model, scale and terrain contacts. Trace which surface hides the house. Preserve river levels for the first comparison. Try a wider bowl and a stepped bank in plain diffuse light. Reject a floating end, buried doorway, square pit or change to a real route.
2. **Water and trees.** Make the lip, falling water, impact and downstream rapids readable in order. Confine spray to the falls. Break the cliff outline with rooted pines and ledges where the land supports them. Leave a glimpse of pale roofs from the approach and a clearer reveal from the spur.
3. **Light and materials.** Use the contrast of white tile and pale stone against deep green and shaded rock. Let side light catch the terraces. Recheck under cloud and at dusk with shadows off. A permanent spotlight or uniform mist would hide failures of shape.
4. **Distance and return.** With labels hidden for diagnosis, check that the shelf and crossing separate at play distance. At survey distance retain the bend, gorge, wooded bowl and known settlement, in that order of scale. Rotate through the occluding ridge and return. Check again with normal HUD and discovery. Enter the local frame with ordinary rendering, then come back out. Keep visual acceptance on the original report open until the player view has been compared.

These are proposed checks for the exterior. Changing the river profile, moving rooms or replacing the kit needs separate evidence. The atlas should preserve the result of the terrain work at all distances.
