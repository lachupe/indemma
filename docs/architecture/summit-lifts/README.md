# Summit lift limits

FIX.798 · 2026-12-20

Which of the 46 unmet targets in the first isolated lift trial describe a summit above nearby land?
Compare the existing floor, requested rise, land reading and ways out for each case. Use the existing
map and compiled land locally. No external model run or paid data.

## Local comparison under ADR 0443

**26 of the original 46 rooms remain summit rooms.** A stated hilltop reading takes precedence over the
name. An implied hilltop needs a name that places the room on top. A hill group can have no summit.
Check each summit against outdoor ground sharing a side on the drawn map, including the hill's own flanks.
Leave out uphill walks and other summits unless the path descends to them. Keep adjoining level summit
walks level. Use the same contacts when checking the final floors.

- 118735 Atop a Whispering Mountain is a high basin with a frozen lake. Compare it with 118736 and 118740.
  The icy path climbs east to 118734 Howling Mountain. That peak has slopes falling away around it.
  Compare it with 118735, 118733, 118741 and 119073. Neither target depends on distant 15187.
- 8543 On a Steep Slope says the walker has reached the top. 8256 Trail beside a Peak describes the
  view from this peak toward a taller one. Keep both. 9606 Atop the Carrock is a stone top with a
  down exit. Record the drop separately when no horizontal comparison exists.
- Remove eight hillsides (114220, 111332, 20917, 20969, 8663, 14726, 116255, 7814), four slopes
  (118647, 15620, 8688, 14651), three cliff feet (8735, 113000, 15171) and rolling downs (8523).
  The last describes travel across several small hilltops, without locating a single crest.
- Remove the nest on a ledge (114558), treetop (17831), hut (113199) and implied high ground on the
  moors (7049). The moor drops to the west and south but its description places no summit here.

## Historical perimeter trial

The original 46 are a useful test set. **Keep the 9.2 m lift cap and the walking constraints.**
The isolated lift pass lacks the holds used in the room solve. Restoring vertical exit pairs
holds 12 of the 43 capped rooms. Three of these would otherwise try to rise above their own up exit
(8688, 8735, 116255). The other 31 still reach the cap. The three without a horizontal comparison
are listed separately below. None of these counts is a claim about a new release.

| Trial on existing ground floors | Met | Capped | Held below target | No perimeter |
|---|---:|---:|---:|---:|
| Original isolated lift pass | 1,434 | 43 | 0 | 3 |
| With nearby vertical exit pairs held | 1,355 | 31 | 91 | 3 |
| With those pairs and canyon members held | 1,353 | 31 | 93 | 3 |

The last trial exposes 81 more shortfalls outside the original set. The actual bake also applies
channel and silent room holds, walk clamps, area solves, hand statements and later floor changes.
Read the step 7y `summit_floors` result after baking. It recomputes the highest surrounding ground
room, reports the final deficit with its earlier `summit_solve` record, and identifies new shortfalls or
a changed limiting room. The 157 compiled summits without a ground core or floor in this snapshot
are listed outside the 1,480. A missing floor is never a pass.

### Three vertical cases

All three have only a down exit. These are ground floor differences from the existing world.
The visible height can also include a raised room or tree.

| Room | Room below | Ground difference (m) | Reading |
|---|---|---:|---|
| 9606 Atop the Carrock | 9601 A Path Starting at the Foot of the Carrock | 1.2500 | Flat stone deck above its foot |
| 114558 Steep Hillside in Great Heights | 113170 Narrow Goat Trail | 8.0009 | Nest on a ledge |
| 17831 Atop a Lofty Tree | 6294 Towering Pines | 0.0000 | Tree crown, check the tree elevation separately |

### Why a larger lift would be risky

- Only 27 of the 43 have a hilltop reading. Eight are hillside, four slope, three cliff foot and one downs.
  The hill compiler also uses top words in names and otherwise picks the member with highest relative height.
  For example, 113000 is at a cliff foot in the shadow of a peak. Its name contains the word peak.
- Thirteen missed by less than a metre. Flowery Hilltop missed by 0.0041 m. Keep the unrounded comparison.
  A Weathered Peak missed by 48.4845 m. The two rooms need different investigation.
- Twenty-two belong to groups with multiple summits. The 134-room group around the Tower Path has 24 summits.
  The same path limits five of the original 43. Test the grouping and the local gradient before changing heights.
- In a diagnostic trial each perimeter contact went to the nearest summit by number of internal walks,
  with equal distances shared. Contacts unreachable from every summit stayed shared. Sixteen limiting
  rooms fell outside the corresponding local comparison. Substituting these local targets reduced lifts
  in 335 rooms and lost 87 passes against the full perimeter criterion. ADR 0443 replaces the perimeter criterion.

### Method

Use the compiled world with SHA-256 prefixes `86d9b0cb9bbfaa` for landform_groups.json,
`1f88d108efb326` for room_land.json.gz and `de000e413e002c` for heights.json.
The baseline is the terrain code at c8961bc759. Take floors of rooms with a core,
call `landform_field.summit_rims`, add `hill_lifts` once and compare with `summit_results`.
Repeat with the nearby pairs returned by `room_heights.exit_edges` on those IDs and then
their union with `landform_field.canyon_rooms`. No new bake or change to the input floors.
The threshold is 0.5 m above the highest non-hill perimeter room. Separate hill bodies and empty
cells are outside this comparison. The table uses the original trial, sorted by missing rise.
The local column says whether the limiting room remained in the nearest-summit trial.
The hold column marks the vertical pairs in the second trial.

| Summit | Read form | Limiting room | Short (m) | Local | Hold |
|---|---|---|---:|---|---|
| 112926 Flowery Hilltop | hilltop | 112845 The Tower Path | 0.0041 | no | — |
| 118647 Slope on the North Face of a Spur | slope | 118658 Mountain Staircase | 0.0578 | yes | vertical |
| 114220 Steep Hillside | hillside | 113998 Ruin on the Decaying Road | 0.1369 | yes | vertical |
| 16901 On a Flat Hilltop | hilltop | 16309 Etched Trail | 0.1388 | no | — |
| 7941 Hills | hilltop | 7931 Trail up the Mountain | 0.1711 | yes | — |
| 12732 Bleak Grassy Hills | hilltop | 12773 A High Clifftop | 0.2658 | no | — |
| 8543 On a Steep Slope | hilltop | 8546 On a Cliff | 0.2746 | yes | — |
| 111332 Steep Forested Hillside | hillside | 111380 Rugged Range of the Emyn-nu-Fuin | 0.3000 | yes | — |
| 8523 Rising Hills | downs | 8501 Path among the Mountains | 0.4319 | yes | — |
| 20917 Larch Woods | hillside | 20916 Lonely Tree | 0.5129 | yes | — |
| 113199 Deteriorating Hut | hilltop | 112845 The Tower Path | 0.6145 | no | — |
| 113615 Road to the Grey Havens | hilltop | 112845 The Tower Path | 0.7277 | no | — |
| 20969 Moist Hornbeam Wood | hillside | 20962 Crowded Ash Trees | 0.8849 | yes | vertical |
| 111877 Small Peak | hilltop | 111955 Solitary Precipice | 1.0510 | yes | — |
| 15620 Gentle Slope | slope | 15619 River Overlook | 1.1632 | yes | — |
| 8337 On Top of a Mountain | hilltop | 8257 Trail Leading Upwards | 1.4279 | yes | — |
| 119097 The Hills between the Misty Mountains | hilltop | 15187 Misty Mountains | 1.7951 | no | — |
| 8688 Slope up the Mountain | slope | 8687 Near the Top | 2.0187 | yes | vertical |
| 8735 Broad Ridge | cliff_foot | 8734 Broken Ledge | 2.1692 | yes | vertical |
| 1340 Grassy Hill | hilltop | 112845 The Tower Path | 2.1964 | no | — |
| 8331 On Top of a Mountain | hilltop | 8333 On the Mountainside | 2.2434 | yes | — |
| 14558 Hilly Overlook | hilltop | 14544 White Valley | 2.3977 | no | vertical |
| 111893 Barberry Hilltop | hilltop | 111955 Solitary Precipice | 2.4729 | no | — |
| 113000 Hill in the Shadow of a Peak | cliff_foot | 112845 The Tower Path | 2.7853 | no | — |
| 14651 A Steep Mountain Slope | slope | 14650 Misty Mountains | 3.0119 | yes | — |
| 119096 The Hills between the Misty Mountains | hilltop | 15187 Misty Mountains | 3.2941 | yes | — |
| 7049 Bruinen Moor | hilltop | 7032 Edge of the Moors | 3.4104 | yes | vertical |
| 8256 Trail beside a Peak | hilltop | 8211 Source of the River | 3.6125 | yes | vertical |
| 16327 Lofty Zenith | hilltop | 16326 Verdant Mesa | 5.7092 | yes | — |
| 8663 High on a Mountainside | hillside | 8668 High on a Mountain | 5.8830 | yes | vertical |
| 14726 Decrepit Mountain Trail | hillside | 14731 A Rocky Ledge | 6.7482 | yes | — |
| 14559 Hilly Overlook | hilltop | 14544 White Valley | 6.9729 | no | vertical |
| 15171 Before the Great Peak | cliff_foot | 15187 Misty Mountains | 7.1427 | no | — |
| 14557 Hills of Hollin | hilltop | 14544 White Valley | 7.3996 | yes | vertical |
| 118734 Howling Mountain | hilltop | 15187 Misty Mountains | 8.1740 | no | — |
| 15117 A Lonely Hill | hilltop | 15187 Misty Mountains | 8.4172 | yes | — |
| 15034 The Low Hills | hilltop | 14969 The Top of Moria Walls | 8.5461 | no | — |
| 14677 A Small Knoll | hilltop | 14642 Rocky Mountain Path | 10.3049 | yes | — |
| 118735 Atop a Whispering Mountain | hilltop | 15187 Misty Mountains | 11.4240 | no | — |
| 116255 Dangerous Climb | hillside | 116256 Dangerous Climb | 12.1750 | yes | vertical |
| 7742 The High Hill | hilltop | 7770 Broken Mountains | 17.5305 | yes | — |
| 7814 Worn Foothills | hillside | 7829 High in the Dark Mountains | 26.4631 | yes | — |
| 15053 A Weathered Peak | hilltop | 15187 Misty Mountains | 48.4845 | no | — |
