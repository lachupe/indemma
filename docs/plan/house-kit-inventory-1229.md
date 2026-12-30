# House kit inventory, 29 December 2026

[House kit track](house-kit-track.md) · [FIX.2246, old sides](../tasks/backlog/fixes/FIX.2246.md) · [FIX.2248, buildings and towers](../tasks/backlog/fixes/FIX.2248.md)

The user asked on 29 December, “Add this report to the house kit track, we need to continue with this mundaine task and switch all sides.”

## Latest verified pack, 30 December 2026

[Current migration plan](house-kit-migration-1230.md). Arch checkout ba3f8c9c9b and main a4ff71d72f pin world-237857c2. The room, cave shell and side files matched all three Git blobs at world commit 3d11c681c17e. Of 30,057 rooms, 3,847 belong to shells. Zero old full-height sides, zero old shell-only records and zero unresolved side keys. **174 low sides remain**, 158 elven and 16 earth. No eaves in this side table. Audit client loading separately.

The only removed keys since world-b57018b5 were south 111185, west 114373 and west 8044. Check what now occupies those edges before sign-off. Arch evidence is in `storage/topics/rv-outdoor-28/dec30/check-237857c2/`.

| Frame | Low sides |
|---|---:|
| space:valinor | 37 |
| space:rivendell-2 | 36 |
| space:antti-s-summer-cottage-near-warrens | 36 |
| space:the-coastal-path | 21 |
| space:the-path-over-the-bruinen | 13 |
| space:lorien | 12 |
| space:western-zones | 6 |
| space:a-space-in-rohan-1 | 4 |
| space:the-vestibule | 3 |
| space:magica-s-home | 3 |
| space:orodreth-s-private-bedroom | 3 |

## Previous pack, 30 December 2026

The first recount after wide1229b used the Git objects of world-b57018b5 at store 0cd24f8b41
as pinned by main df6f5363f5. The shared Arch checkout still pointed to the earlier world at the time.
All 30,057 rooms were present. The old side count fell from 6,705 to **zero**. Shell-only references
also fell to zero and there were no unresolved keys. This verifies the baked side table only.

**177 low walls remain** out of 214, including 161 elven low walls and 16 earth crests.
Of these 39 are in the Rivendell frame and 13 on the Path over the Bruinen.
Arch House kit owns the low-wall models. Keep checking openings and missing buildings as well.
See `storage/topics/rv-outdoor-28/dec30/check-b57018b5/` on Arch for counts.json and remaining.tsv.
The figures below are the earlier comparison baseline.

## Baseline and next action

Installed client 4d478bd92e, world-f63629d3, before wide1229b. Of 30,057 rooms, 3,056 touch 6,705 legacy sides.
A further 214 sides use low walls. The first count of 6,834 included 132 shell-only sections and missed three shared
sections. Count a side once by frame and edge, even if it carries several old meshes. Both adjacent rooms can be affected.
Exclude edges fully owned by the cave shell from the exposed count. Keep their 9,254 stored records in the deletion audit.
The census measures baked references. It cannot certify what a camera actually shows.

1. After the new world is installed, check its client and pack match. Recount from its checkout on Arch.
   Do not use files staged before the side and shell steps finish. A failed bake can contain the previous files.
   Save to a fresh directory, preserving the original baseline.

       I=../storage/topics/rv-outdoor-28/inventory
       PYTHONPATH=. python3 "$I/recount.py" "$I/check-$(git rev-parse --short HEAD)-$(date +%s)"

2. Compare counts.json and remaining.tsv with check-f63629d3. Resolve unknown edges before declaring a pass.
   Take remaining sides by shared cause and mesh family. Check the board and mark ownership before dispatch.
   First inspect Blue Mountains halls and fort interiors, then settlements, isolated buildings and underground transitions.
   Cover the 397 sides outside registered sites as well. Keep the existing work boundaries for Moria and Ost-in-Edhil.
3. Replace at the source. Keep culture, room descriptions, door direction, stairs, adjoining walls and visibility intact.
   Never hide a missing part by omitting the wall. Check both approaches, every storey and the inside after the bake.
   Track low walls, parapets and eaves separately through zero even though the original ticket excluded them.
4. Require zero unexplained old references. Check dormant shell geometry, client fallbacks, model lists and exports
   before deleting asset folders. Verify pillars, rubble, shelves, stairs, cave mouths, arches and door leaves separately.
   Preserve the new house parts, cave shells and unrelated sign and nature systems.
5. For each place record exterior, interior, reviewed layout and verified walk separately. A clean side audit is
   only one check. The approach, roof cutaway, player visibility and exits must also work.

## Main spaces

| Space | Rooms | Rooms touched | Old sides | House-part sides | Low walls |
|---|---:|---:|---:|---:|---:|
| space:bree | 186 | 48 | 70 | 316 | 0 |
| space:fornost-erain | 118 | 15 | 14 | 205 | 8 |
| space:lorien | 90 | 4 | 8 | 14 | 18 |
| space:rivendell-2 | 138 | 11 | 10 | 245 | 38 |
| space:tharbad | 102 | 7 | 8 | 132 | 0 |
| space:the-dwarven-halls-of-the-blue-mountains | 108 | 100 | 199 | 0 | 0 |
| space:the-grey-havens | 172 | 1 | 4 | 262 | 0 |
| space:homestead-road | 27 | 2 | 2 | 10 | 0 |

All ten old Rivendell sides include openings. Two also have wall geometry. Check waterfall 8030, statues 105081,
smithy 8012, training yard 96845, vineyard route 101335, 8020, 101332–101334 and balcony 104123.

## All registered site types

1,373 sites in 1,345 spaces. 528 have old sides, including 123 mixed. 200 show new house parts without legacy sides.
645 have neither signal. These include natural terrain, other renderers and possible omissions. Ten rows use reading IDs
and may be partial. Shared spaces can appear more than once. Rivendell is filed as a house and Blue Mountains as underground halls.

| Type | Sites | With old | Of which mixed | New only | Neither |
|---|---:|---:|---:|---:|---:|
| barn | 35 | 22 | 1 | 4 | 9 |
| barrow | 40 | 24 | 4 | 1 | 15 |
| camp | 13 | 7 | 3 | 1 | 5 |
| cave | 311 | 47 | 1 | 1 | 263 |
| cave_system | 58 | 17 | 3 | 0 | 41 |
| cellar | 37 | 18 | 4 | 13 | 6 |
| city | 6 | 6 | 5 | 0 | 0 |
| elven_home | 24 | 7 | 1 | 3 | 14 |
| ent_house | 1 | 1 | 0 | 0 | 0 |
| farm | 42 | 30 | 9 | 7 | 5 |
| fort | 18 | 16 | 6 | 1 | 1 |
| garden | 13 | 10 | 8 | 2 | 1 |
| grove | 8 | 1 | 0 | 0 | 7 |
| house | 248 | 122 | 27 | 106 | 20 |
| hut | 61 | 36 | 4 | 9 | 16 |
| inn | 26 | 13 | 1 | 10 | 3 |
| lair | 110 | 6 | 1 | 0 | 104 |
| mill | 7 | 6 | 2 | 0 | 1 |
| mine | 18 | 8 | 4 | 0 | 10 |
| nest | 17 | 5 | 1 | 1 | 11 |
| orc_camp | 9 | 6 | 1 | 0 | 3 |
| other | 25 | 11 | 1 | 2 | 12 |
| path | 23 | 3 | 1 | 1 | 19 |
| ruin | 2 | 0 | 0 | 1 | 1 |
| shaft | 22 | 4 | 0 | 0 | 18 |
| ship | 6 | 0 | 0 | 3 | 3 |
| shop | 16 | 4 | 0 | 7 | 5 |
| temple | 13 | 7 | 1 | 5 | 1 |
| tent | 9 | 2 | 0 | 0 | 7 |
| thicket | 3 | 0 | 0 | 0 | 3 |
| tower | 39 | 25 | 10 | 11 | 3 |
| town | 1 | 1 | 1 | 0 | 0 |
| tree_house | 55 | 19 | 1 | 6 | 30 |
| underground_hall | 24 | 21 | 13 | 0 | 3 |
| village | 29 | 21 | 9 | 5 | 3 |
| water | 4 | 2 | 0 | 0 | 2 |

## Checks that catch incomplete conversions

- The 18 exterior fort plans differ from the 18 fort sites. The Last Bridge plan covers 22 rooms with no old
  side. The whole 69-room space still has 35. Only the Old Castle of the Lone-lands shows new sides alone among
  fort sites. Verify its tower support before counting it finished.
- Of 213 houses with up to three rooms, 91 have old sides, 102 new only and 20 neither. Of 283 one-room
  indoor sites outside cave shells, 140 have old sides. 72 of 160 legendhome frames still touch old sides.
- The cave shell covers 3,822 rooms across 607 frames. Of 369 cave and system sites, 286 are entirely covered
  and 64 still touch old sides. 786 sides use cavekit and 415 hewn. Moria accounts for 2,442 legacy sides overall.
- Families overlap. Dwarven 3,159, Mannish 1,100, cavekit 786, Númenórean 771, hewn 415, elven house 363,
  timber 356, elven 278, ruined elven house 79, rough 27 and orcish 15.
- Of 6,705 old sides, 5,107 use wall geometry without gates, 1,047 both, 376 gates without wall geometry
  and 175 other pieces. Inspect WallKits, CaveKit, TownKit, NatureKit, KitStair and SideKitDraw. Retire
  old loading and warming paths only after their consumers move.

Arch evidence in `~/mume/storage/topics/rv-outdoor-28/inventory/` includes index.html, inventory.zip,
sites.tsv, places.tsv, forts.tsv, legacy.tsv, outside.tsv and rooms.tsv. Use the 29 December tables as a baseline.
