---
id: "FIX.245"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
legacy_id: "FIX.245"
owner: "unassigned"
landed: "7b7131eab9ef 2026-12-12"
asked_user: "2026-12-16 7b7131eab9ef 184db4c85e949cc8 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.245 — Props seeded from the map's frozen contents: loose objects left by players (38085's canoe) rank lowest
## Goal and scope

The user, 2026-10-17: room 38085 Deadend Tunnel draws a canoe. The map's contents for it say "A canoe has been left
here.", very likely an object a player dropped on the day the zone was mapped. "Such content should be regarded as the
least important when rendering."

93 rules in data/props/rules.json read the map's frozen `contents` (`boat-seen` matched 38085's canoe). A mapped
contents line is a snapshot: fixtures a room always has (a fountain, a moored ferry) sit beside loose objects that
were only passing ("has been left here", "lies here", "is lying here", a corpse, a dropped weapon or boat).

## Acceptance

- Loose-object lines in the map's contents seed no prop by default, or rank below everything the room's
  description and hand entries give, and never take a prominent place or a limit slot.
- Fixtures named in the contents (moored at a quay, a fountain, a well) still seed as now; the line between the two is
  explicit (a word list or the item database), with the reason recorded.
- The live room contents (MMapper Room.Contents, FEAT.24's loot pictures) show what is really there now.
- 38085 draws no canoe on the map's say-so alone.

## Validation

props_smoke plus a check on 38085; a count of the props that disappear map-wide, reviewed before landing.

## Decisions and evidence

Prompt: the user's message of 2026-10-17. Related: FEAT.24 (live ground items as pictures; the "selective models"
part of FEAT.24 not built yet).

## Handoff / resume

Review the affected rooms below before landing. The eligibility policy lives in `data/props/rules.json`
(`prop.frozen_contents` in the facts registry). It applies before word-rule limits, stored reading quote checks,
and the catalogue fixture fill. Explicit drops take priority over a fixture classification.

Offline comparison on the current prop layer’s inputs from `origin/main` at `eaff3f6610`. The unchanged replay
matched the shipped layer across all 30,057 rooms. Both runs used the same map, readings, hand layers, and registry.
Baked prop entries were compared by prop name, including appearance and side, in each room.

**195 baked prop entries disappear in 193 rooms.** The new plan includes 5 additional entries,
for a net decrease of 190 (30,513 to 30,323).

38085 Deadend Tunnel had a `boat-seen` candidate from the saved canoe line. The registry already kept that
candidate out of the shipped layer. The new word dump has no boat candidate and the baked reading still
places the rubble at the south end.

This changes bake output. The coordinator’s landing bake will write the updated props layer.

The targeted Python run passed 148 tests and the synthetic `props_smoke` passed 6,097 checks.
The full gate hit sandbox write and socket restrictions. The working branch `fix/245-codex`
is based on `0c0203985d`.

### Rooms with removals

| Mapper ID | Room | Removed prop entries |
|---:|---|---|
| 734 | Blackened Corridor | `corpse:skeleton` |
| 757 | Dense Forest | `boat` |
| 870 | On a Cliff | `boat` |
| 1582 | Fireplace | `barrel` |
| 1730 | Fishermen's Supply Shop | `rope` |
| 2154 | Lair of the Ratheads | `bones` |
| 3193 | Wandering Path in the Old Forest | `roots` |
| 3219 | Wandering Path in the Old Forest | `roots` |
| 3220 | Wandering Path in the Old Forest | `roots` |
| 3246 | Wandering Path in the Old Forest | `roots` |
| 4730 | Secret Back Room | `barrel` |
| 5133 | Back Laboratory | `barrel` |
| 5284 | Ruined Overlook | `corpse:skeleton` |
| 5926 | Secluded Valley | `corpse:skeleton` |
| 6489 | A Ridge of Hills | `corpse:skeleton` |
| 6919 | Sinister-looking Cave | `barrel` |
| 7585 | Under the Sarcophagus | `corpse:skeleton` |
| 7872 | Barracks | `barrel` |
| 7879 | Musty Room | `barrel` |
| 8691 | Dark Valley | `corpse:body` |
| 9169 | Scorched Mansion | `corpse:skeleton` |
| 9179 | Musty Room | `barrel` |
| 9420 | At a Checkpoint | `barrel` |
| 9573 | Bear Trap | `barrel` |
| 9763 | Inside Mirkwood | `log` |
| 10089 | In a Thick Forest | `roots` |
| 10346 | Darkbottom Ravine | `corpse:skeleton` |
| 11230 | The Boat House | `boat` |
| 12035 | Inside the Shed | `barrel` |
| 12467 | Dry Grass | `corpse:skeleton` |
| 12844 | A Ruined Home | `corpse:skeleton` |
| 12949 | Abandoned Camp | `corpse:body` |
| 13671 | Beneath the Mountain Pass | `corpse:skeleton` |
| 14201 | Gathering Hall inside the Mountain | `corpse:skeleton` |
| 14743 | The Festering Lake | `boat` |
| 15690 | Hidden Camp | `barrel` |
| 15741 | Scorched Earth | `corpse:skeleton` |
| 15914 | Below the Nest | `corpse:skeleton` |
| 16154 | Canyon Floor | `corpse:skeleton` |
| 16169 | In a Low-roofed, Sloping Tunnel | `corpse:skeleton` |
| 16177 | The Treasure Cave | `corpse:skeleton` |
| 17165 | Crumbling Chamber | `corpse:skeleton` |
| 17194 | Shallow Pit | `corpse:skeleton` |
| 17210 | A Small Shack | `barrel` |
| 17212 | Storage Pit | `barrel` |
| 17923 | A Storage Cellar | `barrel` |
| 18322 | A Bloody Field | `corpse:skeleton` |
| 18793 | Battlefield Tomb | `corpse:skeleton` |
| 20466 | The Smothering Plants | `bush` |
| 20929 | Overgrown Gullies | `roots` |
| 21131 | A Knotted Briar | `bush` |
| 21139 | A Gnarled Congested Tangle | `log` |
| 21938 | Toppled Passageway | `corpse:skeleton` |
| 37201 | Chamber of Mazarbul | `bones` |
| 37369 | An Icy Passage | `corpse:skeleton` |
| 61040 | Small Cavern | `corpse:skeleton` |
| 66715 | An Old Cellar | `barrel` |
| 77054 | An Overgrown Stone Well | `corpse:skeleton` |
| 79995 | Entrance to the Great Hall | `corpse:skeleton` |
| 79997 | The Great Hall of Celepharn | `corpse:skeleton` |
| 80000 | The Great Hall of Celepharn | `corpse:skeleton` |
| 80003 | Rubbish Heap | `corpse:skeleton` |
| 80005 | The Maze of Glass and Mirrors | `corpse:skeleton` |
| 95768 | A Large Echoing Storeroom | `barrel` |
| 96188 | Sleeping Room | `bed` |
| 97154 | Inside a Fallen Tree | `corpse:skeleton` |
| 98064 | The Bottom of a Dark Chasm | `corpse:skeleton` |
| 98121 | Light Forest on the Riverbank | `boat` |
| 98304 | A Deserted Cave | `roots` |
| 98613 | Below a Sunken Tree | `corpse:skeleton` |
| 98622 | Nest of the Snakes | `corpse:skeleton` |
| 98623 | Storage Chamber | `barrel` |
| 98628 | A Dark Burrow | `corpse:skeleton` |
| 98820 | Below the Tall Oaks | `log`, `roots` |
| 100981 | Storage Cave | `corpse:skeleton` |
| 102778 | A Solemn Hut | `barrel` |
| 104515 | A Small Pond | `boat` |
| 104838 | Deep inside the Ground | `corpse:skeleton` |
| 105261 | Rocky Bottom | `corpse:skeleton` |
| 105437 | Steeply Rising Ground | `roots` |
| 105440 | Very Foul, Stinking Water | `corpse:skeleton` |
| 105525 | Sleeping Quarters | `pot` |
| 105774 | Barracks | `barrel` |
| 105916 | Razed Sleeping Quarters | `corpse:skeleton` |
| 105922 | Hidden Cellar | `chest` |
| 105925 | Rotting Roots | `mushrooms` |
| 106053 | Low Hills of Mirkwood | `roots` |
| 106084 | Darkling Woods | `corpse:skeleton` |
| 106317 | Webbed Forest | `corpse:skeleton` |
| 106434 | Mirkwood Forest | `corpse:skeleton` |
| 106625 | Sinister Forest | `roots` |
| 107219 | Dirty Pantry | `barrel` |
| 107236 | Huge, Rotten Trunk | `mushrooms` |
| 107342 | Among the Twisted Roots | `roots` |
| 107547 | Tangled Beeches | `hedge@north` |
| 107998 | Grove of Wicked Plants | `corpse:skeleton` |
| 108225 | A Collapsed Cave under the Boulder | `corpse:skeleton` |
| 109236 | Cluster of Cocoons | `corpse:skeleton` |
| 109268 | A Horrifying Chamber | `bones` |
| 109269 | Chamber Covered by Spider Webs | `corpse:skeleton` |
| 109285 | Narrow Tunnel | `corpse:skeleton` |
| 109559 | Storage Room | `barrel` |
| 110116 | Gate-watchers' Hut | `barrel` |
| 110147 | Dining Hall | `barrel` |
| 110726 | Crude Chamber | `corpse:skeleton` |
| 110816 | Disused Storeroom | `boat` |
| 110927 | Sloping Riverbank | `corpse:skeleton` |
| 111250 | Broad Shelf | `corpse:body` |
| 111269 | A Prison Cell | `corpse:skeleton` |
| 111731 | Filthy Pen | `corpse:skeleton` |
| 111811 | Ancient Grove | `corpse:skeleton` |
| 111831 | Dank Storeroom | `barrel` |
| 111853 | Wet, Humid Canyon | `corpse:skeleton` |
| 112051 | Giant's Home | `barrel` |
| 112352 | Foul Sunless Bog | `log` |
| 112364 | Stinking Pile of Refuse | `corpse:skeleton` |
| 112482 | Storage Cave | `barrel` |
| 112598 | Large Cave | `corpse:skeleton` |
| 112787 | Grasslands below the Tower Hills | `corpse:skeleton` |
| 113044 | Tavern's Cellar | `barrel` |
| 113129 | Small Cavern | `corpse:skeleton` |
| 113191 | Below an Overhang | `corpse:skeleton` |
| 113243 | Staer's Private Lab | `corpse:skeleton` |
| 113432 | Mess Tent | `barrel` |
| 113701 | Wheat Fields | `hay` |
| 113721 | Storage Room | `barrel` |
| 113790 | Underwater Grave | `corpse:skeleton` |
| 113884 | At the Ruin of a Farm | `corpse:skeleton` |
| 114213 | Spider's Nest | `corpse:skeleton` |
| 114285 | Constricted Forest | `roots` |
| 114287 | Darkened Forest | `corpse:body` |
| 114312 | Root Filled Dead End | `roots` |
| 114318 | In a Depression in Mirkwood | `roots` |
| 114358 | Sleeping Quarters | `barrel` |
| 115082 | Hewn Tunnel | `tool_rack` |
| 115163 | Mouth of a Foul Cavern | `roots` |
| 115196 | Misty Forest | `corpse:skeleton` |
| 115205 | Dead End | `corpse:skeleton` |
| 115405 | Small Cave | `corpse:skeleton` |
| 115510 | Backroom | `barrel` |
| 115537 | Inside the Orc Barracks | `barrel` |
| 115851 | Depths of a Basalt Lair | `corpse:skeleton` |
| 115952 | Lair | `corpse:skeleton` |
| 115990 | Rancid Larder | `barrel` |
| 116187 | Filthy Cave | `barrel` |
| 116463 | Ruined Bedchambers | `corpse:skeleton` |
| 116951 | Cold Cellar | `corpse:skeleton` |
| 117119 | Wolves' Den | `bones` |
| 117122 | Soggy Brush | `roots` |
| 117259 | Seedy Cavern | `barrel` |
| 117446 | Dried-out Brook | `corpse:skeleton` |
| 117604 | Ruined Vineyard | `corpse:skeleton` |
| 117641 | Guard Watering Hole | `barrel` |
| 117649 | Bill Ferny's House | `barrel` |
| 117840 | Rocky and Heath-covered Hills | `corpse:skeleton` |
| 117932 | Mess Hall | `barrel` |
| 117949 | Muddy Excavation | `corpse:skeleton` |
| 117973 | Underground Beach | `boat` |
| 117985 | Subterranean Beach | `boat` |
| 118154 | Cow Shed | `hay` |
| 118190 | Musty Forest near a Road | `roots` |
| 118322 | Pillared Chamber | `corpse:skeleton` |
| 118459 | Black Tunnel | `corpse:skeleton` |
| 118501 | Halls of the Morruhk | `bed` |
| 118516 | Bowl-like Pit | `corpse:skeleton` |
| 118594 | Burned Cavern | `corpse:skeleton` |
| 118596 | Dead-End in a Large Cavern | `corpse:skeleton` |
| 118601 | Burnt-out Forge in a Collapsed Cavern | `corpse:skeleton` |
| 118602 | Littered Grounds in the Cavern | `corpse:skeleton` |
| 118605 | Decaying Cages in the Cavern | `corpse:skeleton` |
| 118607 | Trickle in a Collapsed Cavern | `corpse:skeleton` |
| 118618 | Dank Cellar | `barrel` |
| 118627 | Dusty Old Cabin | `bed` |
| 118681 | Gloomy Prison Cell | `bedroll` |
| 118693 | Hanging Webs | `corpse:skeleton` |
| 118725 | Dark Grotto | `bedroll` |
| 118864 | Rough Cavern | `corpse:skeleton` |
| 118890 | Wall of Crude Chains | `corpse:skeleton` |
| 119066 | Leader's Bedroom | `chest` |
| 119284 | Food Dump | `barrel` |
| 119371 | Old Cellar | `barrel` |
| 119473 | An Ancient Chamber | `corpse:skeleton` |
| 119889 | A Foetid Lair | `corpse:skeleton` |
| 120318 | Undulating Hilltops | `corpse:skeleton` |
| 120493 | Wide Fissure | `corpse:skeleton` |
| 120776 | End of a Fusty Passage | `corpse:body` |
| 120872 | Thorny Grassland | `corpse:skeleton` |
| 121029 | Deep Gully | `corpse:skeleton` |
| 121030 | End of a Gully | `vine` |
| 122295 | Cluttered Storeroom | `barrel`, `boat` |
| 122735 | Burial Chamber | `corpse:skeleton` |
| 123190 | Food Cellar | `barrel` |
| 123194 | Behind the Stalactites | `corpse:skeleton` |

### Additional prop entries

- 5133 Back Laboratory gains `shelf`.
- 102778 A Solemn Hut gains `corpse:body`.
- 115952 Lair gains `corpse:body`.
- 116187 Filthy Cave gains `counter`.
- 120776 End of a Fusty Passage gains `corpse:skeleton`.

Review 2026-12-12 (Bug Fixes session): the `also_props` lines (the skeletons) are drawn again, as the user decided on the
sorted review of 2026-11-03 ("unticked skeleton lines stay in also_props (loot that may be predrawn, actionable on
entry)"); they stay out of the word rules' texts. The removal list above counts some of them: the landing bake's own
count is the true one.
