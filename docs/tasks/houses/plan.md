# Houses: census and pilot plan (FEAT.271 with FEAT.297)

Research only, 2026-11-23, read against main `d669bd748` and the world baked by package s1123a. No game, bake or data
file changed. Every number below comes from one read-only command, run from a worktree root:

    python3 docs/tasks/houses/census.py                 # all of section 1 and the numbers quoted later
    python3 docs/tasks/houses/census.py --near=11230,11344,11331,11360,11394,11404    # the pilot's rows
    python3 tools/place_walls_census.py --buildings     # the wall census of FIX.616 (all building rooms, towns included)

The census's header defines who counts and each fault's threshold.

## The short version

- **322 free-standing buildings** stand in the open world (814 rooms); 36 more belong to towns and stay as they are.
- **232 of them are the problem:** their rooms are drawn on the land with kit walls round the room. **The 90 others
  already are what FEAT.271 asks for**: an instance behind a door, and 69 of those have a model on a levelled pad.
- So the job is mostly **moving the 232 onto the path the 69 already use**, not building a new system.
- The walls rarely leave their rooms: of the 232, 2 have a wall piece off the room's outline and 1 stands apart from its
  doorstep. What the eye most likely reads as drift and crumbling is **walls following a slope** (77 buildings on sloped
  land, 45 with stepping walls, see 1.2) and **rooms of one building laid side by side** (a mill's attic stands beside
  the mill as a second roofless box). This reading of the user's word "drift" is mine; the pilot's pictures test it.
- **A level pad is cheap almost everywhere:** for 192 of 219 measured buildings the land moves by 1 unit or less.

## 1. Census

### 1.1 What stands in the open world

| How it is drawn today | Buildings | Rooms | One room | 2-3 rooms | 4+ rooms |
|---|---:|---:|---:|---:|---:|
| **Whole cell**: the room on its own cell, kit walls round it, a lid on top | 122 | 171 | 98 | 19 | 5 |
| **In its room**: a small box inside the room it is entered from, kit walls | 110 | 150 | 87 | 17 | 6 |
| **Instance**: a door or model outside, the inside elsewhere | 90 | 493 | 12 | 37 | 41 |
| **Total** | **322** | **814** | 197 | 73 | 52 |

| Kind (from the rooms' words) | Whole cell | In its room | Instance | Total |
|---|---:|---:|---:|---:|
| Hut, cabin, cottage | 30 | 36 | 14 | 80 |
| Farm, barn, stable, shed | 30 | 31 | 17 | 78 |
| House, home, hall | 27 | 12 | 20 | 59 |
| Tower, keep, fort | 8 | 6 | 22 | 36 |
| Inn, shop, smithy | 9 | 9 | 5 | 23 |
| Temple, shrine, chapel | 2 | 1 | 4 | 7 |
| Mill | 2 | 1 | 2 | 5 |
| Other (words name no kind) | 14 | 14 | 6 | 34 |

Drawn by: **kit walls 212** (110 + 102), a house model over the room 5, neither 15 (the 232 on the land);
**stood model on a pad 69**, gem 2, a plain door or icon only 19 (the 90 instances).

Counted apart, not in the table: 36 by a town; 116 spaces entered by a stair, shaft, cave or path head (nothing
building-shaped outside); 141 reached only from inside another place; 50 INDOORS rooms or spaces whose names are no
building (canyons, ledges, trees: MUME's terrain says indoors, the words do not); 8 drawn as a village icon; 7 hidden.

### 1.2 The faults, measured

A building counts once per fault. Thresholds: 1 unit of slope or step (a room is 16 units, a figure about 1.7).

| Fault, as a player sees it | Whole cell | In its room | Instance | Total |
|---|---:|---:|---:|---:|
| Land under the walls or model is sloped (over 1 unit) | 44 | 29 | 4 | **77** |
| Walls step down the slope (foot differs over 1 unit) | 26 | 19 | - | **45** |
| Wall foot sunk well under the room's floor | 26 | 14 | - | **40** |
| Wall foot hangs in the air (over 0.5) | 2 | 14 | - | **16** |
| Door step: floor and doorstep differ over 1 unit | 13 | 11 | 2 | **26** |
| Gap in a wall, or a closed side with no wall | 1 | 10 | - | **11** |
| Stands apart from its doorstep | 1 | 0 | - | **1** |
| A wall piece off the room's outline (over 1.5 units) | 0 | 2 | - | **2** |
| No model or pad at the way in | - | - | 19 | **19** |
| **Buildings with any fault** | **56** | **48** | **23** | **127 of 322** |

Worst wall step: 7730 Small Hut, 10.6 units on land 3.3 uneven. FEAT.271's own example, 707 A Hunting Cabin, steps 8.0
on 3.5. In the pilot, 11230 The Boat House steps 3.1.

A clean count does not mean the building looks right: a whole-cell building with no fault is still a roofed box filling
its room, which is the 0.8 complaint.

### 1.3 Facts that shape the design

- **Whole-cell buildings are in no space:** only 5 of 122 have a room in a found space, so they cannot become instances
  until a rule makes them spaces. Of the in-its-room ones, 104 of 110 already are spaces.
- **Stacked rooms:** 29 grid buildings have rooms joined by up or down (14 whole cell, 15 in its room). Today each storey
  takes its own cell on the land.
- **Ways in:** 52 grid buildings have two or more dry ways in. Their doorsteps differ by over 1 unit in 10 of them and by
  over 3 in 1. One pad level serves nearly all.
- **Hidden doors:** in **75 of the 232** every way in is flagged hidden, and 8 more have some. The standing rule (a hidden
  way needs no door in the model) would give 75 houses no visible door at all. See decision 2.
- **Small boxes are very small:** in-its-room rooms are drawn at 0.07 to 0.71 of a cell (median 0.44); 51 of 149 are
  under a quarter.
- **Who built them:** 197 of the 322 have a read site: Mannish 132, hobbit 22, Dunedain 9, orc 6, elven 5, Rohan 4,
  Dunland 3, Dwarven 3, Beorning 2. State: intact 69, worn 43, abandoned 34, ruined 34, defiled 5.

## 2. What exists, and the exact gaps

| Need | Exists | Gap |
|---|---|---|
| Outside model at the way in | `bake/building_fronts.py` + `src/runtime/world/building_front.gd`: the model's front on the doorstep's side line, facing it. 132 rows; 108 laid (53 beyond the side, 55 inside the room) | Takes only a way into a **space**; a size per kind, no size by model |
| Level pad, level taken from the door | Same stage: the land under the footprint is set to **the doorstep room's floor**, filled at most 3.1, its rim limited, shrinks or stands inside when it cannot hold; `tests/building_fronts_smoke.gd` holds it | None for one door. Two doors at different heights: the second way needs the stair rule of `socket_fit` |
| No outside walls | `bake/side_compose.py`: a side with a building front gets no wall | Comes free once the room is a space |
| Inside as its own place | Instances (portal frames), kit walls inside, ways through portals | A rule making the 117 whole-cell buildings spaces: `display: portal` exists (`SpaceSchema`), the **space-finding rule** does not cover them |
| Door leaf and state | `DoorLook`, the bake's door decisions (decided 11-09), portals' leaves | Hidden-door rule for houses (decision 2) |
| Seats for special models | Sockets and gems: `bake/socket_bed.py`, `bake/gem_nodes.py`, `tools/gem_spec.py`, 13 rows in `gems_hand.json` | Hand rows, one per place: right for landmarks, wrong for 232 houses |
| Model fit check | `tools/gem_spec.py` measures doors and walls; 12 pieces have a gem sheet | **No ordinary house model has one**; the door position of each must be measured |
| Vacated cell | The height solve already keeps a list of vacated cells (720) | To check in the pilot: the neighbours' floors after the rooms leave the solve |
| Distance shrink | `DistanceDial` with a `landmark` class (FEAT.294, awaiting the user's check) | **No building class**; `BuildingFront` and `PortalIcon` do not read the dial |

**One seat system, not two.** Houses go through `building_fronts` by rule; gems stay for hand-made special places. Gem
rows for 232 houses would be the room-by-room editing the user ruled out.

**How the pad takes its level.** The Dwarven Guard Tower sat at 51.3 with its door at 38.5 because an away gem's bed is
placed by the height solve as a node of its own. Measured on today's gems, solved beds still miss their doorsteps by up
to 4.6 units (the Troll Caves: bed 20.77, doorstep 25.33; the Blackened Outpost: 13.06 against 13.58 to 17.75). So:

> **A house's pad stands at the floor of its main way in. It is never a node of the height solve.** The main way is the
> most-walked one: a road, then a path, then the lowest. Any other way in meets the pad by the walk or stair rule; a way
> over the climb limit is listed, never hidden by raising the pad.

`building_fronts` already works this way, so the rule needs no new height code.

## 3. Where the models come from

No spending: everything below is installed, or in `keep/meshy` (760 folders). About **12 types** cover the 322, Mannish
first since they are two thirds of the read ones.

| Type | Buildings (approx.) | Have | Missing |
|---|---:|---|---|
| Hut, round or lean-to | 40 | `made_hut_round`, `made_hut_lean_to`, Dunland round house | |
| Cottage | 40 | `entrance_cozy_cottage`, `_medieval_cottage`, `_tudor_cottage` | |
| Village house | 59 | `urgent_village_house_timber_mannish`, `_thatched_long`, `entrance_timbered_house` | |
| Farmhouse or farmstead | 30 | `urgent_village_house_thatched_long`, `mapedits_farmstead_mannish` | |
| Barn | 25 | only `desolation_models_barn_collapsed_timber` (ruined) | **an intact barn**: stand-in thatched long house |
| Stable, shed | 23 | `mapedits_b_stables_wooden_hamlet` (a group, large) | **a small shed**: stand-in kit-built |
| Watermill | 3 | `icons_watermill_ruined_stone`, `assets/nature/fantasytown/watermill.glb` | |
| Windmill | 2 | `mapedits_windmill_post_mill_broken` | a whole one |
| Boathouse | 1-3 | `icons_hythe_boathouse_elven` (elven only) | **a Mannish one**: stand-in timber house |
| Tower | 36 | `ks2_tower_small_mannish`, `_elven`, the Numenorean shell, the roofless watchtower | |
| Inn, shop, hall | 23 | `urgent_town_house_bree_row`, `entrance_gabled_timber_house`, Dunland longhouse | |
| Temple, chapel | 7 | `mapedits_temple_ancient_stone`, `mapedit_dark_chapel` | |
| Ruined house | 34+ | `p1_house_ruined`, the burned Dunlending shell | |

The type is picked by the bake from kind, culture and state, as `TOWER_PICKS` and `HOUSE_PICKS` already do. Non-Mannish
cultures keep their own kit where one exists (the strong-origin rule), else the nearest Mannish type. The three gaps
(intact barn, shed, Mannish boathouse) become rows in `docs/model-requests.md` for the user to price later. Nothing
waits for them.

## 4. Scaling

**Near (0.8).** The whole-cell buildings are the ones that fill their room: they go from 1.0 to a model. Stood fronts
already take far less: median width 6.35 of 16 units, about 0.4. So 0.8 works as a **ceiling**, with a size per kind
inside it (decision 3), and the rest of the room stays yard, with a short path from the door to the room's exit.

**One building, one model.** A building of several joined rooms is one model over their common rectangle, shrunk about
its middle. The bake decides this once. Upper and lower storeys go inside the instance, so a mill's attic stops taking
a cell of its own.

**Far (FEAT.297).** A new dial class `structure`, read once per building by `BuildingFront`:

- Size goes from the near size down to about 0.45 of the room, which is a far factor of about 0.56 for a building at 0.8.
- It shrinks **about its door** on the side line, so the door keeps meeting the doorstep at every distance. A building
  with doors on two sides shrinks about the middle of its doors, and the yard path covers the difference.
- The **pad stays baked at its near size**; only the model shrinks on it.
- The building the figure is in or beside stays at its near size.
- Towers, temples and entrances use the existing `landmark` class (1.0 to 0.8, with a readable minimum).

**Must not change:** bridges, ships, gates, city walls and everything a town draws, town miniatures, hobbit holes cut
into land, cave mouths, and any gem with a room standing on it (Weathertop's crown: its floor is the walk).

## 5. The pilot: the Nen Kalthar hamlet on the Road to Tharbad

Six buildings within ten cells, on both sides of the road. It covers the hard cases in one small place: a two-storey mill with
a cellar, a boathouse on the water, a hillside cabin, a garden hut and a farm with a barn.

| Room | Building | Why it is in | Today (census) | Becomes |
|---|---|---|---|---|
| 11344 + 11351 (+ cellar 119712) | An Old Mill, its attic | Stacked rooms, trapdoor, waterwheel on the river | Walls step 1.4 on 1.8 of slope; the attic is a second box beside it | One watermill model; attic and cellar inside |
| 11230 | The Boat House | Door to the road, landing onto the water | Walls step 3.1 on 3.1 of slope, down to the river | Stand-in timber house on a pad at the road's floor; the water way stays |
| 11331 | Inside a Cosy Hut | Garden, hidden door | Walls step 2.0 | Cottage |
| 11360 | Inside a Small Cabin | On the hills, hidden door | 1.2 of slope | Hut |
| 11394 | Inside a Small Farmhouse | Clean control | No fault | Thatched farmhouse |
| 11404 | Inside the Barn | Clean control, model gap | No fault | Stand-in long house |

**What changes.** (1) A rule makes open-world buildings spaces, limited to this hamlet's rooms by one scope line that is
deleted at rollout. (2) `building_fronts` seats their models, with size per kind and the main-way level. (3) The picks
table gains the house types. Nothing is hand-placed per room.

**Pictures.** Before pictures are taken, off-screen, at `storage/tmp/houses-plan/before/` (boat_house, old_mill,
cosy_hut, hamlet; views in `storage/tmp/houses-plan/views.txt`). After pictures use the same cameras and must show:

1. No kit wall outside any of the six; the sides are land.
2. Each model level on its pad, no step or gap at the pad's edge, no spike, no foot of rock.
3. Each door on its doorstep, walked through both ways, the inside an instance.
4. The mill as **one** building, with no attic box beside it; attic and cellar reachable inside.
5. The boathouse's landing still reaches the water, and no water on the pad.
6. Yard round each model, about 0.2 of the room or more.
7. From far off: the hamlet reads as a hamlet, houses small among small trees (with the dial step).

**Bakes: one**, the landing package's, after the code is complete (no preview bake, by the 11-17 rule). If the look is
wrong, one more for the pilot. The user judges the pictures before any rollout.

**Rollout, each wave one package and one look:**

| Wave | What | Buildings |
|---|---|---:|
| 0 | Pilot | 6 |
| 1 | The other whole-cell buildings; scope line deleted for them | 116 |
| 2 | The in-its-room buildings | 110 |
| 3 | Instances with no model or pad yet | 19 |
| 4 | Far shrink (dial `structure` class) for all, then the old kit-house path deleted and a ratchet at 0 | all |

Held back to a listed exception, not forced: the 13 buildings whose pad would move the land over 3.1 units. They stand
inside their room, or take a smaller seat, by the existing rule.

Checks to add with wave 1, as rules rather than room lists: no outside kit piece on a free-standing building's sides;
pad flat under the model; door within the walk limit of its doorstep.

## 6. Decisions for the user

Each stands alone. The recommendation is what happens if the user just says "go".

1. **Do houses stop being walked into on the map?** Today you see the inside of a farmhouse as a roofed room on the land.
   After this, you see a house from outside, and stepping through its door takes you to its inside as a separate place,
   as with the 90 instances today. **Recommended: yes**, for every free-standing building; it is your 11-13 decision,
   and this only confirms that it also covers the 122 houses that are plain rooms on the map today.

2. **A house whose door the game hides: does the house show a door?** 75 houses have only hidden ways in. Your rule says a
   hidden way needs no door in the model, so they would be blank boxes with no door. **Recommended: show a painted, shut
   door on the doorstep's side**, which you allowed on 11-20 (a painted door with no exit is fine). It shows that the
   house has a door, as any house does, but not that you can pass: the working door appears only once found. The other choice is a plain wall.

3. **How big is an ordinary house?** You said about 0.8 of the room. Today's standing models are about 0.4.
   **Recommended: 0.8 is the most, and size follows the kind**: hut about 0.45, cottage 0.55, house 0.65, farm, barn or
   mill 0.7, hall or temple 0.8. The other choice is every building at 0.8, which brings back large houses in small rooms.

4. **While a model is missing, may a near match stand in?** No intact barn, no small shed and no Mannish boathouse exist.
   **Recommended: yes**: a thatched long house as the barn, a kit-built shed, a timber house as the boathouse, and the
   three go on the model request list for you to price later. The other choice is waiting for new models.

5. **Should the pilot's far-off shrink wait?** **Recommended: yes.** First judge the houses up close in the hamlet, then
   add the shrink with distance as its own step, since that needs your eye on the world-scale view too.

## What could not be verified

- The kinds come from word lists over room names and descriptions: good for totals, not for any single room. 34 are
  "other", and a few non-buildings may remain among them.
- The rule that turns the whole-cell rooms into spaces is designed, not tried; how the neighbours' floors move when these
  rooms leave the height solve is first seen in the pilot's bake.
- "Sloped" and "stepping" are measured on the baked land and the wall pieces. Only the pilot's buildings were checked by
  eye (four off-screen pictures), and those agree with the numbers.
- Model door positions are unmeasured for every ordinary house piece; the type table rests on their written descriptions
  and sizes, and none was placed or rendered for this plan.
- The building counts per model type in section 3 are estimates from the kinds table.
