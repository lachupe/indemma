# The Prancing Pony | Five rooms behind one sign

The square invites you in. The front room gives you a choice. A traveller looking for a bed goes north. The voices, bar and fire are to the west. Beyond the lounge are two different kinds of company.

[Bree](bree-art.md) · [Room evidence](../../data/map/rooms/117.txt) · [Existing inn and portal](../../data/overlays/layout_hand.json) · [Local proposal](../adr/0375-bree-reads-through-hill-hedge-and-road-the-pony-through-its-five-rooms.md)

## Topic acceptance

- Walk north from the sign into the front room at continuous town scale. Walk west twice to the Game Room. Return by the same doors.
- The Common Room opens off the Lounge and the Lodging Foyer off the front room. Leave the northwest corner outside the inn. Preserve Hill Road access to the burrow and Cobble Street access to the stable.
- From the street, see one continuous frontage with the entrance aligned to the sign. From inside, see the partitions and floors without street paving or a phantom sixth room. Check the return and the roof cutaway.
- For the subsequent kit trial use the inn’s pale panels, dark timber, stone base and roofline on a second Bree frontage of a different width. Keep the Pony distinctive through its sign and entrance.

## Room-by-room proof

[ADR 0382](../adr/0382-build-the-prancing-pony-at-bree-scale-and-use-its-look-across-bree.md) settles the layout and architectural direction. The inn is the first trial for the Bree kit described in FEAT.612. The rooms below describe permanent features in the text. Their emphasis and grouping are design proposals.

| Room | Required anchors | Composition and check |
|---|---|---|
| 117078, square outside | Lit street lamp at the edge with a brightly painted hanging board. Large grey stone fountain pouring from the centre. Inn north | Let the sign read against a quiet background. Make the water visible through ripples and a damp rim. A façade sign alone misses the board on the lamp. Leave room to turn west and south and enter from the east |
| 117079, front room | Timber frame, wide pale blue wall planks, timber floor, white bench, huge clock, small windows east towards the stables | The clock marks arrival. Keep the east bench and window view clear. The colour change from exterior plaster should be visible at the door. Check north, west and the return south |
| 117080, lodging foyer | Raised area, rounded opening south, glimpses of corridors and stairs | Use a shallow change of level and a bright worn threshold. Check clearance in both directions. A described view of stairs does not create an exit |
| 117610, lounge | Dim firelight, large stone fireplace and hanging lamps. Bar on the right when entering from the front room, sign on a pillar, painting of Bree behind the bar | Let the fire warm nearby wood and leave the rafters dark. Preserve the north passage to the common room and west door to the game room. Smoke must leave the people readable |
| 117611, common room | One central oak table surrounded by smaller tables and chairs. A map of Bree and two mugs on the table. Board of the Free Peoples | Make the large table the focus and give the board a clear approach. Keep the map a local furnishing that reveals no hidden game information. Return south |
| 117612, game room | Two tables, four comfortable chairs, marble chessboard with ivory and ebony pieces. High north window towards Bree-hill | The quieter room needs space between groups. Frame the hill through the high window. Keep the eastern door traversable |

## First rounds

1. **Sight lines.** Follow the whole route at normal zoom. Verify the door under the sign, the foyer’s rounded opening and the lounge layout. Check that the cutaway reveals no blank enclosure people could mistake for a room.
2. **Materials.** In the December 15 front-room view the clock is visible, but the pale blue planks and white seating are difficult to identify. Inspect their placement, scale and tint before changing exposure. Keep the timber floor and investigate the paving visible across the cutaway.
3. **Sources of light.** Separate the public rooms from quieter windows. Test softer reflected firelight on the lounge ceiling, daylight on the east bench and shelter beneath the porch. Preserve actual room darkness and the player’s light state.
4. **Signs of use.** Try a worn threshold, a scuffed area under the bench and splashes at the fountain. Add each only where the material and use support it. Loose equipment and visitors from a recorded room state do not become permanent scenery.
5. **Player walk.** Ask someone familiar with the Pony to find lodging, the notice board and the quieter game room. Ask where the entrance felt ambiguous or a familiar detail was missing. Retain the exact observation and show the same view after addressing it.

At a distance, keep the roof group, open square and change of road direction. In the street, preserve the board, moving water and entrance. Close up, let the blue wall, clock, painting, mugs and chess pieces repay a second look.

## First playable building

The model came from the image library entry `men/buildings/prancing-pony-front`. Use the detailing at playing zoom. The user judged this exact building too small. The source GLB has one mesh, one material and 9,723 triangles. Its bounds measure 32 wide, 18 deep and 14 high in model units. It supplies no separate modular parts.

At Grid.SIZE 16 the front row spans 48 units. The back pair spans 32, giving a maximum depth of 32 and a missing northwest cell. These are nominal floor dimensions before eaves, porch and wall thickness. Extending the frontage by half through additional bays keeps the windows and doorway human-sized. Stretching the mesh to the bounding rectangle would fill the missing corner and distort the openings.

Trial a long main hall with a connected rear wing over the two northern rooms. Compare a lower rear pitch with a cross-gable. Test two visible storeys plus dormers against the equally tall stable and the view from Westhill Way. The final ridge height remains open.

The long ridge runs along the street. The porch breaks the eaves over the entrance at the east end of the three-room frontage. Adjust the spacing of windows and dormers to the real rooms. The fire in the Lounge gives the chimney a place to stand.

```text
North ↑
outside inn    Common Room      Lodging Foyer
                    |                 |
Game Room ─────── Lounge ─────── Front Room       Stable
                                      |              |
Old East Road ─ Old East Road ─ Sign and fountain ─ Cobble Street
```

Check the corner north of the Game Room from Hill Road. Keep the burrow approach clear. Check the stable from Cobble Street and the front room's east windows. Inspect the baked building groups where the stable touches the inn. ADR 0334 joins adjacent roofed cells inside instances. Resolve any accidental grouping at the building definition before drawing the roof. Keep the wall closed between buildings.

### Order of work

1. Reproduce FIX.1174, the visible interior walls, with the original shell. Keep a second miniature as a lasting check.
2. Use FIX.1172 and MAPEDIT.1450 to recover the five floors, real openings and uninterrupted player scale. Walk each route before adding ornament.
3. Fit the FEAT.633 house kit to the long street wall, continuous roof, return around the back and recessed corner. Compare first in plain daylight with the sign, fountain and stable in view. Show this view for the first visual decision.
4. Walk through the porch. Cut away the upper structure together, keep the street wall of the neighbouring stable intact and restore the whole roof on departure. A visible upper storey adds no navigable floor.
5. Check each room against the table above. Repeat at dusk with the street lamp, lounge fire and window light. Test the reverse approach from the stable as well as the road.
