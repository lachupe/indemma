---
id: "FIX.1123"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The branch's own tests and proof named in this record pass on current main"}
topic_plan: "self"
fast_check: "the tests named in this record"
deep_check: "one bake or live check named in this record"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1123 — Place automatic props using the room's sky, terrain and reading

## Acceptance

- Props that need a sky (trees, crystals on open ground, flag furniture) are placed only where the room's own roof answer allows (`prop.sky`), and water props only where `prop.water` allows.
- Hanging formations and floor formations are told apart in the registry and rr-7; the source corrections below are applied or sent to the found-layer owner.
- Raised by FIX.1118 (crystals on open ground at Rocky Hills): none stands there after the bake.

## Decision after review HOLD

`Baker.placement_allowed` owns `prop.sky` and `prop.water`. It checks reading props, rows and exits, flag furniture, word-rule candidates and contents fixtures before they can merge with or suppress another item. One roof answer covers both recorded sky and hand roofs. Trees and boats afloat need open sky. Small crystal clusters need cover. Underwater terrain also excludes boats afloat and land props. The bank tally counts surviving land props after the cap and the removal of landmarks seen through a way.

`PropSlots.moorings` chooses berths at runtime from layout neighbours and unmapped sea or lake water. The word rules and the reading decide whether a room names a ford. `Baker.drop_seen_beyond` uses each prop kind's landmark designation independently of its placement slot, so an edge ford seen through a way belongs in the room beyond.

The prop registry and rr‑7 distinguish hanging formations from floor stalagmites. Mixed readings can still supply a floor item where the room describes one. The rr‑7 answers for nearby mines distinguish the local workings from features seen far away. The design decision is recorded here pending a numbered ADR. The shared counter could not be reached to reserve a number.

## Source corrections and follow-ups

| Room | Source decision or follow-up |
|---|---|
| 17155 `mm:17155` Half-flooded Cavern | rr‑7 `p0` describes stalactites overhead. **Sky request for the found-layer owner**. `SHALLOW` currently gives open sky, but the description gives a ceiling inside a dark grotto. Record underground sky. |
| 99390 `mume:14255637` A Dark and Muddy Culvert | rr‑7 `p0` describes stalactites hanging from roof-stones. **Sky request for the found-layer owner**. `SHALLOW` currently gives open sky for a stone-vaulted passage under the East Road. Record covered sky. |
| 116024 `mume:9616090` A Damp Cave | **Sky request for the found-layer owner** (review of fix/1118-crystals-1216). `CAVERN` with a recorded open sky; a damp cave reads covered. Record underground sky. Its GUILD banner set is the same either way. |
| 119741 `mume:5567340` A Huge Mailbox | **Sky request for the found-layer owner** (same review). `INDOORS` with a recorded open sky; reads covered. Record roofed sky. |
| 1635 `mume:16159699` Warriors' Guild | **Sky request for the found-layer owner** (same review). `CITY` with a recorded open sky; the reviewer reads the guild as covered, so the flag set's outdoor `target` replaces `training_dummy`. Check the words and record roofed sky if covered. |
| 21985 `mume:1324557` A Small Forge | **Sky request for the found-layer owner** (same review). `CITY` with a recorded open sky; reads covered, so the weapon shop takes the outdoor set. Record roofed sky. |
| 260 `mume:578063` The Nan Duin | rr‑7 `f8` gets `place=far` for the holes in the cliff south of the river. |
| 516 `mume:5204677` Worn Trail | rr‑7 `f6` gets `place=far` for mining in the surrounding foothills. |
| 519 `mume:13918510` Worn Trail | rr‑7 `f6` gets `place=far` for signs of mining in the hills to the north. |
| 2630 `mume:3560451` A Wide Path | rr‑7 `f7` gets `place=far` for the quarry seen north of the path. |
| 116472 `mume:13553090` A Tributary to the Nen Kalthar | The ford is south, in 11183 `mume:4956527` A Ford on the Way to Tharbad. The edge landmark is removed from the tributary and kept in the crossing. |
| 9601 `mume:6390640` A Path Starting at the Foot of the Carrock | The description places the start of the path on the bank, and rr‑7 `p0` gives the ford an unknown place. The bake keeps the reading's ford. A reread can decide whether it stands beyond the room. |
| 1646 `mume:11274839` Light Jetty | The baked candidate stays. A berth here can depend on water in the land raster. |
| 95766 `mume:9709941` Ferry at Avallone | The recorded sky is open. The words describe the ferry's deck, sail and harbour, so the bake leaves the candidate for runtime placement. |
| 1714 `mume:10309700` Small Cove and 119475 `mume:16511885` Landing in the Forest | Both open-sky boat candidates stay. |
| 158 `mume:8947166` Stream Crossing and 2742 `mume:15346063` Budge Ford | Both local crossings stay. The trail crosses the stream on stones at 158 and planks cross The Water at 2742. |
| 518 `mume:6305685` Foothills and 119109 `mume:4696707` Mouth of a Cavernous Passage | The local mine shaft and the red-stained floor formations both stay. |

The cave reread corrections also cover other entries that mapped hanging formations to floor props. A room's rr‑7 record names the corrected item IDs and the ticket under `reader.corrections`.

## Raw terrain and indoor filters from the review

| Word rule | Change |
|---|---|
| `tree-seen` | Removed `indoor: false`. Placement uses the recorded sky and hand roof. Applied the same change to the standalone `orchard-name`, `orchard-desc` and `hollow-tree-desc` tree rules. |
| `crystals-desc` | Retains the terrain list. A future word-rule change needs to recognize the material independently of terrain and carry the cluster size into placement. The gate excludes explicitly small clusters under open sky. |
| `stalagmites-seen`, `stalagmites-desc` | Match floor-stalagmite wording only. Retain the cave terrain lists pending word-rule coverage of stated floor formations at cave mouths and in other terrain classes. |
| `mine-desc`, `mine-name` | Retain their terrain and indoor filters. A future word-rule change needs to distinguish local workings from workings seen at a distance, as rr‑7 does for the readings. |
| `ford-seen`, `ford-desc` | Retain the water terrain lists until the word rules can identify a local crossing on other terrain from its evidence. |
| `boat-afloat-left` | Retains the water terrain list for otherwise ambiguous contents wording. A future word-rule change needs evidence of a fixed boat afloat to distinguish it from a boat stored on land. Runtime still owns the berth. |

## Layer comparison against origin/main

Compared with `origin/main` at `9548a7c3ce`. The layer still has 30,057 rooms. The item count goes from 30,420 to 30,325. 128 room records differ. 98 change placed items and 30 change provenance only.

| Room | Change and reason |
|---|---|
| 260 `mume:578063` The Nan Duin | Removed `mineworks@south`. rr‑7 places it far away because the holes are in the cliff south of the river. |
| 516 `mume:5204677` Worn Trail | Removed `mineworks`. rr‑7 places it far away because the mining describes the surrounding foothills. |
| 519 `mume:13918510` Worn Trail | Removed `mineworks@north`. rr‑7 places it far away because the signs of mining are in the northern foothills. |
| 1635 `mume:16159699` Warriors' Guild | The guild trains in an open yard. Outdoor flag set drops `training_dummy` and adds `target`. |
| 1714 `mume:10309700` Small Cove | The boat seller works on the open shore. Outdoor flag set drops `counter`, `shelf`, `barrel` and adds `stall`, `crate`. |
| 2630 `mume:3560451` A Wide Path | Removed `mineworks@north`. rr‑7 places it far away because the quarry is seen north of the path. |
| 3310 `mume:15645259` A Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 3311 `mume:15999200` A Cave | Removed `stalagmites`. The evidence refers to a hanging formation (“Small stalactites hang like daggers”). |
| 5679 `mume:6596681` Rocky Plains | Removed small `crystals` under open sky. |
| 6910 `mume:8797519` A Little Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“Large stalactites hang from”). |
| 7989 `mume:11570877` Pier on the Bruinen | The pier is open to the river. Outdoor flag set drops `counter`, `shelf` and adds `stall`. |
| 8043 `mume:14364494` Pet Stand | The open-air pet stand already has its stand. Outdoor flag set drops `counter`. |
| 8608 `mume:2040946` Icy Cave | Removed `stalagmites`. The evidence refers to a hanging formation (“numerous icicles and stalactites hang”). |
| 8609 `mume:12292860` Natural Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Several massive stalactites hang from the”). |
| 8612 `mume:6491210` Dried-up Underground Stream | Removed `stalagmites`. The evidence refers to a hanging formation (“stalactites hang from the ceiling”). |
| 8672 `mume:928337` Inside the Cold Crack | Removed `stalagmites`. The evidence refers to a hanging formation (“ice stalagmites and stalagtites”). |
| 9232 `mume:1904185` Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“Stalactites hang”). |
| 9234 `mume:11387986` A Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“stalactites peppering the ceiling”). |
| 9235 `mume:5719290` Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“short stalactites that have escaped”). |
| 9315 `mume:4903208` A Tunnel Junction | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 9432 `mume:16649802` Midst of a Quarry | Removed `stalagmites`. The evidence refers to a hanging formation (“shadows of stalactites dance”). |
| 9444 `mume:5874698` Hidden Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“Stalactites still hang true”). |
| 9460 `mume:12287965` Passage into the Depths | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 9469 `mume:8544951` Narrow Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“the protruding stalactites”). |
| 10350 `mume:12189565` In the Hill | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 11576 `mume:525943` A Landing | The merchants work on open docks. Outdoor flag set drops `counter`, `shelf`, `barrel` and adds `stall`, `crate`. |
| 14670 `mume:10224475` An Underground Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 16174 `mume:12876225` In a Natural Cave | Removed `stalagmites`. The evidence refers to a hanging formation (“small stalactites hanging from the roof”). |
| 17155 `mm:17155` Half-flooded Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“The ceiling is dotted”). |
| 17242 `mume:2918554` Fish Market of Dwaling | The vendors work in the open market. Outdoor flag set drops `counter`, `shelf` and adds `stall`. |
| 17269 `mume:14752090` Large Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“covered with stalactites high”). |
| 17275 `mume:1056982` A Limestone Passage | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 17920 `mume:10444038` Watery Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Large stalactites hang down”). |
| 21371 `mume:16730011` Underground Brook | Removed `stalagmites`. The evidence refers to a hanging formation (“draperies of whitish diaphanous stalactites”). |
| 21936 `mume:15460239` Among the Stalactites | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 37405 `mume:3927041` A Huge Dripping Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“Huge, tapering stalactites mark”). |
| 37931 `mume:12709381` Silent Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“few, small stalactites and stone”). |
| 37974 `mume:3473364` Dark Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“many huge stalactites protrude from the”). |
| 38041 `mume:11058235` Dark Road | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 38045 `mume:10325999` An Underground Stream | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 41084 `mume:15970158` Underwater Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“large stalactites indicate that the”). |
| 60214 `mume:14819651` A Huge Dislocated Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 60825 `mm:60825` Dark Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“icy stalactites that slowly drip onto”). |
| 60834 `mume:4996670` Chasm Trail | Removed `stalagmites`. The evidence refers to a hanging formation (“Small stalactites have formed on the”). |
| 96845 `mume:1647928` Warrior Training Yard | The guild trains in an open practice yard. Outdoor flag set drops `training_dummy` and adds `target`. |
| 99390 `mume:14255637` A Dark and Muddy Culvert | Removed `stalagmites`. The evidence refers to a hanging formation (“dirty, fragile stalactites”). |
| 101931 `mume:5508334` Inner Cave | Removed `stalagmites`. The evidence refers to a hanging formation (“Blackish stalactites reach down”). |
| 102622 `mume:6685430` Meeting Room | Removed `stalagmites`. The evidence refers to a hanging formation (“a bright gem suspended from”). |
| 107798 `mume:2818493` In a Dank Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Small stalactites hang down”). |
| 108248 `mume:7088197` Eerie Reflections of Light | Removed `stalagmites`. The evidence refers to a hanging formation (“stalactites are hanging from the”). |
| 108615 `mume:12303922` Underground Ravine | Removed `stalagmites`. The evidence refers to a hanging formation (“grey stalactites hanging”). |
| 109290 `mume:11589950` Underground Spring | Removed `stalagmites`. The pool and spring answer had absorbed a separate ceiling formation. |
| 109642 `mume:8459446` Limestone Corridor | Removed `stalagmites`. The evidence refers to a hanging formation (“broken remnants of stalactites”). |
| 109688 `mume:6521591` Diverging Tunnels | Removed `stalagmites`. The evidence refers to a hanging formation (“the stunted stalactites hanging down from”). |
| 109699 `mume:15800011` Pool in the Nest | Removed `stalagmites`. The evidence refers to a hanging formation (“Thin, pointed stalactites hang”). |
| 109827 `mume:2546042` Bottom of a Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“resemble black icicles”). |
| 109828 `mume:920858` End of a Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Stalactites of various sizes hang”). |
| 109829 `mume:9099642` Tenebrous Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 109831 `mume:1680200` Tenebrous Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 110697 `mume:8584256` A Damp Cavern with a Sarcophagus | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 110907 `mume:6873200` Stalactite Cave | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 111069 `mume:15046790` Narrow Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“large smooth stalagmites hang”). |
| 111816 `mume:15621128` Forgotten Mineshaft | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 112067 `mume:7459997` Broad Cavern Entrance | Removed `stalagmites`. The evidence refers to a hanging formation (“great gaping maw”). |
| 112150 `mume:3962997` Vast Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 112166 `mume:10652059` Cavernous Slope | Removed `stalagmites`. The evidence refers to a hanging formation (“covered with grey fungus”). |
| 112306 `mm:112306` Sharp Turn | Removed `stalagmites`. The evidence refers to a hanging formation (“needle-like fingers as dark stalactites”). |
| 112398 `mm:112398` Damp Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Many stalactites of different lengths hang”). |
| 112600 `mm:112600` Hidden Cave | Removed `stalagmites`. The evidence refers to a hanging formation (“colourful stalactites”). |
| 113126 `mume:1162620` Underground Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“several large stalactites in a cluster”). |
| 113127 `mume:15183471` Long Winding Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Stalactites hang from the ceiling”). |
| 113315 `mm:113315` Apple's Orchard | Kept the tree. The orchard word rule now adds provenance using the recorded open sky. |
| 113374 `mume:16533678` Small Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“a few stalactites hanging from its”). |
| 113524 `mume:7222429` A Dark Tunnel | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 113543 `mume:9723817` Rocky Hills | Removed small `crystals` under open sky. |
| 114194 `mume:11488850` Rising Cave | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 114593 `mume:2064268` Docks on the Bank of the Water | The docks face the open river. Outdoor flag set drops `counter`, `shelf`, `chest` and adds `stall`, `crate`. |
| 115405 `mume:14743360` Small Cave | Removed `stalagmites`. The evidence refers to a hanging formation (“stalactites hang from the ceiling”). |
| 115672 `mume:11037084` Damp Cave | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 115679 `mume:2146313` Glistening Cave | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 115811 `mume:8244298` Side Cave | Removed `stalagmites`. The evidence refers to a hanging formation (“Large stalactites hang from the ceiling”). |
| 115826 `mume:11688731` Vast Basalt Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“large stalactites hanging from”). |
| 115831 `mume:1994901` Twisting Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Large, grey stalactites hang”). |
| 115860 `mume:8854247` Rocky Ledge | Removed `stalagmites`. The evidence refers to a hanging formation (“stalactites are close”). |
| 115876 `mume:11528580` Narrow Ledge above a Dark Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“large stalactites hang in”). |
| 115877 `mume:14264379` Wide Ledge around a Dark Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“large stalactites that hang”). |
| 115879 `mume:8448072` Narrow Ledge above a Dark Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“huge stalactites”). |
| 115880 `mume:1839859` Low Roofed Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“large stalactites protruding”). |
| 115881 `mume:5751291` Narrow Twisting Tunnel | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 115882 `mume:11404085` Wet Corner of a Dark Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“small stalactites lining”). |
| 115883 `mume:7632230` Stagnant Underground Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“Huge stalactites, as large around”). |
| 115884 `mume:11890816` Stagnant Underground Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“A pair of huge stalactites hang in the darkness over the lake”). |
| 115886 `mume:10157477` Stagnant Underground Lake | Removed `stalagmites`. The evidence refers to a hanging formation (“Large stalactites hang like chandeliers”). |
| 115887 `mume:963123` Open Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“like spikes in the vast”). |
| 115897 `mume:3254505` Dark Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“some almost touching the floor”). |
| 115898 `mume:8285641` Corner of a Dark Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“stalactites hang from the ceiling here”). |
| 116026 `mm:116026` Dripping Grotto | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 116044 `mume:2620612` Stale, Murky Pool | Removed `stalagmites`. The evidence refers to a hanging formation (“some stalactites in the ceiling”). |
| 116219 `mume:15135545` Frost-rimmed Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“enormous ring of icicles now hang”). |
| 116472 `mume:13553090` A Tributary to the Nen Kalthar | Removed `ford@south`. The crossing stands in the room reached by the south way. |
| 116570 `mume:15664787` Heart of the Mountain | Removed `stalagmites`. The evidence refers to a hanging formation (“black stalactites hanging down from the”). |
| 116572 `mume:13123760` Ruined Troll-hole | Removed `stalagmites`. The evidence refers to a hanging formation (“Small stalactites hang from the ceiling”). |
| 116779 `mume:3858642` At Twin Columns | Removed `stalagmites`. The evidence refers to a hanging formation (“ceiling straws and drapery”). |
| 117458 `mume:11928652` Cavern Spring | Removed `stalagmites`. The evidence refers to a hanging formation (“A long stalactite hangs from”). |
| 117620 `mume:14742156` Narrow Alley between Wooden Houses | The shop flag belongs to an open alley. Outdoor flag set drops `counter`, `shelf` and adds `stall`. |
| 117698 `mume:15866523` Practice Yard | The three walls enclose a yard open to the sky. Outdoor flag set drops `training_dummy` and adds `target`. |
| 118708 `mume:1596495` Crumbling Cavewall | Removed `stalagmites`. The evidence refers to a hanging formation (“ground with sharp stalactites”). |
| 118711 `mume:211772` Black Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 118717 `mume:8331595` Beneath the Stalactites | Removed `stalagmites`. The evidence refers to a hanging formation (“large, jagged rocks jutting down”). |
| 118908 `mume:13705593` Low Roofed Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“Some tiny stalactites can be”). |
| 118913 `mume:13530621` Low-roofed Tunnel | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 118924 `mume:6554656` Muculent Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“mucous-laden stalactites hang across the roof”). |
| 118929 `mume:5259802` Crawlspace | Removed `stalagmites`. The evidence refers to a hanging formation (“tip of a tiny stalactite”). |
| 119145 `mume:7562505` Watery Descent | Removed `stalagmites`. The evidence refers to a hanging formation (“Stalactites in plenty hang from”). |
| 119211 `mume:14532873` Granite Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“needle-like stalactites reaching down”). |
| 119334 `mume:5505341` Natural Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“Big stalactites hang from the ceiling”). |
| 119377 `mume:5511307` Rough, Natural Cave | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 119448 `mm:119448` Rocky Excavation | Removed `stalagmites`. The evidence refers to a hanging formation (“Stalactites hang from the roof”). |
| 119478 `mm:119478` A Subterranean Alcove | Removed `stalagmites`. The evidence refers to a hanging formation (“slimy rock extensions hanging down”). |
| 119883 `mm:119883` An Open Cavern | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |
| 119887 `mm:119887` An Open Cavern | Kept the floor formation. Removed word-rule evidence triggered by the ceiling wording. |
| 119888 `mm:119888` An Open Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“glittering stalactites hung like fairy-tale icicles”). |
| 119965 `mm:119965` Enormous Shale Cavern | Kept the floor formation. Removed word-rule evidence triggered by the ceiling wording. |
| 121051 `mume:10142875` Bends of an Underground River | Removed `stalagmites`. The evidence refers to a hanging formation (“stalactites hang from the ceiling”). |
| 121125 `mume:13384665` End of a Wet Tunnel | Removed `stalagmites`. The evidence refers to a hanging formation (“bulbous stalactites hang from”). |
| 123133 `mume:6384190` Abandoned Cavern | Removed `stalagmites`. The evidence refers to a hanging formation (“an enormous stalactite hangs like a”). |
| 123194 `mume:14309680` Behind the Stalactites | Removed `stalagmites`. The registry previously mapped hanging ice to this floor prop (“numerous sharp”). |
| 123224 `mume:3884091` Wet Tunnel | Kept the floor formation. The word-rule evidence now cites the passage naming a stalagmite. |

## Validation and branch state

Fetched `fix/crystals-1118` at `865b95053e` and incorporated its one-roof placement and tests in the working files. The worktree's Git metadata was read-only, so a recorded merge is pending. The props layer was regenerated and all edits are uncommitted.

The saved FIX.245 word dump reproduced all 30,057 shipped room records when replayed with the unmodified `origin/main` bake. A Python replay checked the old word-rule outputs in all 135 rooms affected by the rule edits and updated 134 dump records. `tools/props_bake.py` baked the updated dump. The wrapper starts Godot, so this run used the Python entry point.

```text
python3 -m pytest -q tests/test_props_bake.py tests/test_props_sky_layer.py tests/test_props_layer_fresh.py tests/test_props_seen_beyond_layer.py tests/test_fact_owners.py
155 passed, 40 subtests passed in 56.91s
```

The registry suite also passed all 7 tests, and `tools/props_reread.py check` reported 0 problems. Runtime placement and pictures await in-game verification.

## Branch review 2026-12-16

Branch origin/fix/codex-1123 (reviewed 2026-12-16): keep as the design source for FIX.1118 and FIX.1123. It holds Baker.placement_allowed (owns prop.sky / prop.water, one roof answer for trees and crystals), hanging vs floor formations in the registry and rr7, landmark designation, new tests (test_props_sky_layer, test_props_bake) and a regenerated props layer; it contains fix/crystals-1118 (the first half) and the stage_note "HOLD rework passed Python checks". It cannot merge: it is based on tools/props_bake.py and data/overlays/props.json.gz, which FEAT.606 (1f0702db21) moved into bake/props/ pieces. Left (medium, needs a bake batch): port Baker.under_its_sky / placement_allowed and the two tests into bake/props/decide.py and the pieces, drop the props.json.gz and rules.json merges, regenerate. The FIX.1123 source-correction table (sky requests for rooms 17155 and 99390) goes to the found-layer owner. The v0.2.2 tag does not contain it; branch land/v022 is only a scratch merge of it.
(The record of FIX.1123 came from that branch; main did not have it.)

## Slice 2026-12-16 (fix/1118-crystals-1216): the sky and water part

Done on main's bake/props/ (see FIX.1118's slice): `Baker.placement_allowed`, one roof answer, every placement path through it,
flag sets by the roof answer, the bank tally after the cap and the seen-beyond drop, the four tree word rules without
`indoor: false`, facts rows prop.sky and prop.water. Left open here: hanging vs floor formations (registry and the stalagmites
word rules), the rr-7 corrections (`place=far` mineworks, reader.corrections), the `landmark` designation for the ford, and the
six sky requests for the found-layer owner (17155, 99390, 116024, 119741, 1635, 21985; table above).

Count on today's map (corrects the "about ten" of the first hand-over report): 23 rooms with a game flag set change their roof answer
(terrain list to recorded sky or hand roof, all covered to open); 15 of them switch from the indoor to the outdoor furniture set, the
other 8 have one set for both (herbs, trough and hay, banner, mailbox).

## State 2026-12-22

Read against main f8f05de054: only the sky and water part is on main (ported as 57d8f55b0a and e203d3e3cb). Still missing: hanging versus floor formations (stalactites alias to stalagmites) and 85 corrected room readings; the ford landmark rule and six sky requests are open. The old branch (a6086e13ea) does not merge (5 content conflicts, 3 modify/delete): retire it and finish the rest on a new branch from main. FIX.1118 and FIX.1131 do not cover it.

## Note 2026-12-24

Branch fix/1123-refix-1224 @ eec265b3a2 (from main 95d38da78b), pushed, not landed; no gate, no PLEASE LAND. Changed: stalactites and icicles no longer alias to stalagmites (none, queued for hanging models); stalagmite word rules match stalagmites only; 85 rr-7 readings from a6086e13ea applied (main had not changed them); ford marked a landmark, with a test and the prop.room row updated. Unrun: tests, gate, bake, screenshots. tests/test_props_seen_beyond_layer.py now counts fords and may fail until the props are rebaked. Still open: the six sky requests for the found-layer owner; after a bake check that 116472 lost ford@south and Rocky Hills has no crystals. mume:2190589 p1 (kind stalagmites, note hanging stalactites, verdict mismap) was not among the 85 and is unchanged.

## Independent review 2026-12-24 · eec265b3a277 · verify-reviewer-1224

- reviewer: verify-reviewer-1224
- model: sonnet
- day: 2026-12-24
- sha: eec265b3a277
- verdict: hold
- check: test_props_bake.py
- remaining: port test_hanging_formations_have_no_floor_prop from a6086e13ea; six sky requests to the found-layer owner; bake and pictures
- source: <storage>/verify-queue/review-green-1224.md
- holders: verify-reviewer-1224
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · fea62f5835 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: fea62f5835
- verdict: hold
- check: test_props_bake.py
- remaining: rows 8672 p0 and 119211; six sky requests; pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1123.md
- holders: verify-reviewer-1224, Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · ca884d0bc5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: ca884d0bc5
- verdict: land
- check: test_props_bake.py
- remaining: skies of 17155, 99390, 116024, 21985; pictures 113543 and 5679 after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1123.md
- held_by: verify-reviewer-1224, Opus reviewer a7dbdd863452399d2 (independent, read only)
- answers: the test is ported (76adb249fb, c3054bc418), the two wrong rows are corrected (ca884d0bc5); sky requests and pictures stay open on the ticket
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-25

Skies, 2026-12-25 (Bugfixing). 99390 (a stone-vaulted culvert under the East Road): underground, fix/1123-culvert-sky-1225, needs a found refresh and a bake. 17155: has the user's look-only underground reading of 2026-10-10, a sky row would take it out of its place: left. 116024 A Damp Cave: stays open; the user put this level into the world (MAPEDIT.158, 2026-10-26: "this whole level of Under and Overhang fits perfectly in the actual world. No need to make it an instance.") and no cave rock is drawn in the open world. 21985 Small Forge: a clearing with a roofed forge, the roof is the smithy's: stays open. 119741 and 1635: their words give no roof: stay open. No sky request is left. Still to do: pictures of 113543 and 5679 after the bake.

## Independent review 2026-12-25 · 4aa2aa1a0b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4aa2aa1a0b
- verdict: hold
- check: test_readings_shipped_plain_run.py
- remaining: readings_ground.json is stale for 99390 (drips withheld under the open sky): land after FIX.1664 and write the ground layer again; found refresh, bake, pictures of 99388 and 99390
- source: storage/topics/bugfixing-1224b/review-independent-1123-2.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · e26cdc2cd5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: e26cdc2cd5
- verdict: land
- check: test_readings_shipped_plain_run.py
- remaining: land after FIX.1664; found refresh, bake, pictures of 99388 and 99390; the open rooms 116024, 21985, 119741, 1635
- source: storage/topics/bugfixing-1224b/review-independent-1123-2.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## 116024 A Damp Cave stays under open sky for now (2026-12-25)

Dropping its hand row sky=open would, after a found refresh, most likely make it a one-room cave instance (find_caves), which the user ruled out for this place (MAPEDIT.158: 'No need to make it an instance'). Tried as 6d3004a624, not landed. Way out to try: a look-only underground reading as 17155 has it, and map:116024 out of tools/place_by_hand/world_caves.json. Review: storage/topics/bugfixing-1224b/review-independent-1123.md.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
