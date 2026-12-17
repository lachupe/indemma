# Houses: dry run of the Shire wave (FEAT.271)

Written by `python3 tools/house_waves.py --shire`. Nothing is applied. Who is in: every building drawn with kit walls on the land whose room, or nearest room with a named area, is in the Shire. To swap a model, edit the row's `model` in `tools/place_by_hand/house_shire.json` and run this again.

**41 buildings: 19 become separate places, 22 are drawn where they stand, 0 refused.**

| Rooms | Name | Drawn today | Place | Front way | Model (installed) | Door m | Seat | Fill / cut | Other ways in |
|---|---|---|---|---|---|---:|---|---|---|
| 2176 | A Small Farmhouse | whole cell | instance | 2175 north | Hobbit_Stone_Cottage | 2.21 | as it stands | 0.00 / 0.23 | - |
| 2389 | A Large Barn | whole cell | instance | 2390 west | Large_Barn | 2.90 | as it stands | 0.03 / 0.02 | - |
| 2410 2411 | A Wooden Cabin | whole cell | instance | 2408 north | Small_Cabin | 1.24 | as it stands | 0.02 / 0.01 | - |
| 2459 | A Poor Smial | whole cell | instance | 2458 east | Hobbit_Hole | 1.75 | as it stands | 0.02 / 0.01 | - |
| 2800 2804 2805 2806 | Small Hobbit Farm | whole cell | instance | 1920 south | Hobbit_Long_Burrow | 1.66 | as it stands | 0.00 / 0.62 | 1921 south, 2799 east, 2807 west, 2810 west |
| 2803 | A Pig Pen | whole cell | instance | 2799 south | Small_Shed | 2.10 | as it stands | 0.06 / 0.24 | - |
| 2825 | General Store | whole cell | instance | 2840 north | Hobbit_Stone_Cottage | 2.21 | as it stands | 0.00 / 0.00 | - |
| 2841 | The Taproom of the Tipsy Cat Tavern | whole cell | instance | 2840 east | Hobbit_Stone_Cottage | 2.21 | as it stands | 0.12 / 1.33 | - |
| 2890 | Tuckborough Barn | whole cell | instance | 2889 south | Barn | 2.58 | as it stands | 0.00 / 0.04 | - |
| 2897 | Brenon Took's Shop of Pipes and Pipeweed | whole cell | instance | 2896 north | Hobbit_Stone_Cottage | 2.21 | as it stands | 0.00 / 0.02 | - |
| 2917 2924 | A Rotten Hut | whole cell | instance | 100523 south | Ruined_Cabin | 1.20 | as it stands | 0.38 / 0.00 | - |
| 2920 | A Tree House | whole cell | instance | 2921 south | Treehouse | 1.00 | as it stands | 0.14 / 0.05 | - |
| 3079 | Old Captain's Home | whole cell | instance | 3078 west | Hobbit_Thatched_Cottage | 1.06 | as it stands | 0.05 / 0.08 | - |
| 17240 17241 | Fish Farm | whole cell | instance | 17243 north | Small_Shed | 2.10 | as it stands | 0.29 / 0.00 | - |
| 18120 | In a Small Hut | whole cell | instance | 18112 east | Hobbit_Thatched_Cottage | 1.06 | as it stands | 0.00 / 0.03 | - |
| 99026 | A Very Small House | whole cell | instance | 99025 north | Hobbit_Hole | 1.75 | as it stands | 0.00 / 0.54 | 99028 west |
| 108540 | Large Barn | whole cell | instance | 114930 north | Large_Barn | 2.90 | as it stands | 0.00 / 0.15 | 114937 west |
| 110144 | Pawn Shop | whole cell | instance | 1881 south | Hobbit_Stone_Cottage | 2.21 | as it stands | 0.01 / 0.35 | - |
| 114942 | Lomek's Warm And Cozy Smial | whole cell | instance | 114941 north | Hobbit_Hole | 1.75 | as it stands | 0.00 / 0.19 | - |

## Refused, and why

| Rooms | Name | Drawn today | Why |
|---|---|---|---|

## Drawn where they stand (the model over the room, no kit wall, nothing moved)

| Rooms | Name | Model | Why not a separate place |
|---|---|---|---|
| 2217 2219 110143 | The Mayor's Office | Hobbit_Stone_Cottage | a hand placed its room 2217 (a map edit's position or size): a space would drop that line |
| 2227 | A Ruined Cottage | Ruined_Stone_Cottage | its trial moved the doorstep's floor by 0.01 (limit 0.01) |
| 2247 | A Stone Farmhouse | Farmhouse | its trial moved the doorstep's floor by 0.03 (limit 0.01) |
| 2248 | A Wooden Barn | Barn | shares 2247's doorstep, whose floor its trial moved by 0.03 (limit 0.01) |
| 2371 | The Weapons and Armour Shop | Hobbit_Stone_Cottage | its trial moved 48 floors round Tookbank by up to 0.30 (limit 0.01) |
| 2372 | Guards Post | Hobbit_Stone_Cottage | its trial moved Waymeet's floor by 0.02 (limit 0.01) |
| 2424 | Hobson's General Store | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:hobbitonsquare |
| 2425 | Heldor's Clothes Emporium | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:hobbitonsquare |
| 2429 | Tembur's Quality Pet Store | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:hobbitonsquare |
| 2461 | A Large Smial | Hobbit_Hole | its rooms are part of a larger place: space:white-square |
| 2464 | Post Office | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:white-square |
| 2473 | A Mill | Old_Mill | its rooms are part of a larger place: space:a-mill-yard |
| 2480 2481 | The Ivy Bush Inn | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:the-green-dragon |
| 2482 | The Green Dragon | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:the-green-dragon |
| 2527 2531 | A Small Barn | Barn | its rooms are part of a larger place: space:the-fields-of-scary |
| 3029 102650 102651 102652 | In a Farm | Farmhouse | only some of its rooms are a space (space:an-elegant-kitchen): the rest would stay on the land |
| 3174 | Mushroom Market | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:rushey |
| 3177 | A Wise Old Hobbit's Home | Hobbit_Hole | its rooms are part of a larger place: space:rushey |
| 17700 | The Mathom-house | Hobbit_Stone_Cottage | a hand placed its room 17700 (a map edit's position or size): a space would drop that line |
| 17722 | Inn Stables | Small_Shed | its rooms are part of a larger place: space:the-green-dragon |
| 17823 | Stables of the River Inn | Small_Shed | its rooms are part of a larger place: space:rushey |
| 18106 18107 18108 | River Inn | Hobbit_Stone_Cottage | its rooms are part of a larger place: space:rushey |
