# Dwarven kit and Blue Mountains follow-up

## Current handover · 28 December 2026, 21:35 CET

The user reopened Moria alongside the Blue Mountains work. This supersedes the earlier hold on Moria. Start with [FEAT.844, Blue Mountains visual acceptance](../tasks/backlog/features/FEAT.844.md) and [the Moria junction plan](moria-junctions.md). Claude confirmed the division on the board in da971fde608d. The fork uses the same bearing rule as Dum Khazdul. Centre ribs on the gate piers. Keep the three road profiles legible.

- Claude session 8d4accec leads FEAT.879, western fork assembly, placement, ways, piece_floor and lighting. Its branch feat/moria-western-fork-1228 included both pending kit tips by 8dd69a6265. The branch is a development build. Its presence does not establish a release. Coordinate dwarven_hall.gd and kit_stair.gd edits before writing. Use ADR 0583. Keep the hall continuous and leave site selection local to the junction work.
- The dwarf kit session owns the shared kit, Blue Mountains and smaller sites. Arch storage/ered1228/fork-kit/index.html is an independent walkable variant of Claude's study. Original unchanged. See supports.js, approach.png and shots/roof.png. The two inner piers at local north 6.25 and −4.6 carry the ribs. The outer ribs follow the cant and the north wall takes a bracket above the guard approach. All 23 offline checks passed and plan.json matched the original byte for byte. The carved lozenge is optional. Study lights remain illustrative. Validate the real return arrow and the multi-storey descent with Claude in the client.
- On Arch, in the assigned client checkout, run `PYTHONPATH=. python3 ../storage/ered1228/verify-installed.py` before scheduling captures. The nb5 baseline flags the absent 97313 relief and room 23's missing authored rows. Compare storage/ered1228/nb5-preflight.txt. The sample grade passed 123 points and the memorial branch has four facing pairs. Neither substitutes for the installed world. The red peak approach is 119449 looking west to 64.
- Check the actual package status. The 22:00 window was unconfirmed. Follow the coordinator's reply to 1a9e333f394a. Do not start a parallel bake.

## First ten minutes after a pause

1. Read the workspace instructions and the assigned checkout's AGENTS.md. On Arch the last checkout was `~/mume/mume3d-dwarf-sites-1228`, clean at `45f4cf83b6`. Check its owner and dirty files before using it. Branches may have moved or been cleaned up. Do not reset a checkout or recreate a missing worktree just to read this plan.
2. Run the following in the assigned client checkout. After a long gap, use fresh board state and the actual landing records over any dates or stage labels below.

```sh
tools/status.py brief
tools/status.py inbox --brief
tools/status.py coordinator status
tools/status.py plan --list
tools/status.py brief FEAT.844
git status -sb
git fetch -q origin main
git log -1 --oneline origin/main
for revision in 77840afd3e 45f4cf83b6 6c5f6d8b35; do
    git branch -r --contains "$revision" --list origin/main
done
for ticket in FEAT.844 FEAT.849 FIX.2181 FIX.2182 FIX.2197 FIX.2215 FIX.2219 FEAT.873 FIX.2188 MAPEDIT.1583 MAPEDIT.1584 MAPEDIT.1585 FIX.2213; do
    tools/task_index.py show "$ticket" | grep -E '^# |^(status|owner|stage|branch|landed):'
done
```

3. Check board history for the two branch names, Dum Khazdul, 97325, 97313, 31, 23 and newer reports. Look for an actual package completion, any hold and the latest world data revision. A missing commit in history can mean a squash or a replacement. Compare the ticket's landed SHA and the actual changes before resubmitting. A landing, an updated world bake and a release to players are three separate facts.
4. If both changes and the corresponding world are available, use an assigned checkout of the combined revision with matching store assets. Record the SHA, bake identifier, machine and view list. If one is missing, verify only what the installed world contains. Check the existing Bake request before asking the current coordinator about a specific missing branch. No duplicate land requests or private full bakes.

## What was complete when we stopped

| Work | Evidence and next decision |
|---|---|
| FEAT.844, capital and main halls | Landed at 4b01d1d581a6, 75 changed rooms. Still needs visual acceptance in the combined world. First shared bake nb5-1228 at a3dc2e22ee. |
| FEAT.849, smaller dwarven sites | Landed at b86dc4b5cc60 and marked done. 160 eligible interiors in 33 frames, 156 with eligible wall panels. These are selection counts, not a claim that every room was seen. |
| FIX.2219, ribs on broader column capitals | Handed to Bake in board request 6bfef7387c33. Use **fix/dwarf-ribs-1228 @ 45f4cf83b6f8365be12c21b6c9db334968abbc16**. Two reviews approved. Ten of ten tests ran and passed, including 263 dwarven hall checks. Three previews inspected. |
| Earlier work inside the rib branch | FIX.2215 removes both false panels between unequal vault bays (8e5e366539). FIX.2197 raises the surrounding canopy (5cdca07722). FIX.2181 restores the indoor slope and landing visibility (dc537ab62a). FIX.2182 keeps wall props off reliefs and piers (73a015a387). All were handed over. Verify each outcome. |
| FIX.2188, Hall of the Dead, and FEAT.873, ruby seams and cavern facets | **feat/dwarf-memorial-1228 @ 6c5f6d8b35980cd307844ec123831df6ecb28a57** includes the inlay branch fe75aca930 and overlaps work. Both handed over. Each gate passed seven checks. Room 23 was previewed with a single-room overlay. Confirm the real baked room. |

At the snapshot main was 98a5503365. Both bold tips were still pending. If still pending, the intended merge order is the rib tip followed by the memorial tip. A trial merge of those two was clean. The older vault tip alone conflicted in tests/dwarven_hall_smoke.gd with the memorial changes. Keep both sets of tests. Check against current main and the map edits too. The coordinator owns integration. The rib change is runtime geometry, but its branch includes the grade change which needs a shared bake.

## First priority — walk the return route and inspect the roof

The user's mnemonic was “S U E S W W N”. The graph has additional repeated steps. The actual loop is below. Follow the exits in both directions, including the house entrance. Use the user's character only with the user present and the required notices. Offline captures and geometry checks suffice while away.

| Movement | Expected rooms and level |
|---|---|
| Start, S, U | 61 Gabil Felak → 18059 stair foot on −2 → 48 stair top on −1 |
| E E S W W | 97311 → 97310 → 97309 → 50 → 97313, upper approach |
| W | 97313 descends to 97325 on −2. The east end has 10 m of level landing, then a 4.6 m fall over 30 m west. Keep the ironworks and western home thresholds level. |
| W N N E E | 97326 → 97328 → 97368 → 60 → 61. Also check the alternate route through 97327. |

- Look west from 97313 and back east from 97325 at eye height. The earlier preview still showed a dark rectangle above the east wall, especially the south half. Determine whether it is an unlit continuation, missing wall, occlusion or clipping. Check the visible floor, headroom and the line of sight to the next columns. No abrupt step, black wedge, floating foot or blocked doorway.
- If the ramp is flat, first inspect 97313 in the baked layout for hillside edges and relief (ed and rl). The earlier bake had a centre height only. Compare tools/place_by_hand/dum_khazdul_ramp.json, bake/layout_py/ground_records.py and src/shared/rooms/room_floor.gd. Check 104156 and 111190, the Rivendell slopes affected by the shared rule. Never treat the old grade sample as proof.
- If black geometry remains, identify what the camera ray hits before changing the room. Distinct past causes were the cross-storey surround, the Gabil Felak canopy and two vault end panels. Check the visible neighbour set and cache, then canopy clearance over the tallest monument. Preserve the high street and real walls.
- Look west and up from 97325 and back from 97326. Keep all four apartment bays one vaulted space. The former straight slab came from closing equal arches of different bay lengths. Keep caps at closed or partial boundaries and differing heights. A roof hole must never expose the sky.
- Compare the capitals against the crosswise arches. Each pair should bear on one arch, with a substantial shaft and stepped top. Preserve authored feet, including the Dum Khazdul rows at ±5.4 and ±5.25 in local coordinates. Ribs follow final positions. Verify turned halls, room scaling, loose columns, a stair opening and damaged masonry. Check the wall piers, brackets and torch clearance again where the ribs moved.

## Second priority — light, height and furnishings

| Where | What passes |
|---|---|
| Hall of Rubies 31, locksmith 70 | Ruby detailing follows the stone. No red alarm-like boxes, torches on the central relief, curtains through piers or shelves inside stone. Check both wall and aisle. |
| Felak Mahal 22 and 25 | Look above the figures and altar. The upper stone must read as a high irregular cavern, with the statues clear of the ceiling. Compare the room words to the result. Distinguish intentional natural stone from a fallback to an old wall kit. |
| Gabil Felak 61, red peak 64, third peak 66, market 40 | Peaks have space above them. Check the red peak from the adjacent approach looking west because its earlier wide shot was too dark. Verify the painted sky and the upper street remain intact. |
| Living city burial hall 23 | Eight sealed granite coffins in paired rows. No loose skeletons. Clear centre aisle, no floating lids or intersecting wall pieces. Inspect both overview and eye view. |
| Forgotten Troll Caves tomb 119194 | Preserve exactly six skeletons as the user directed. Do not apply a global suppression. |
| Smaller sites | Compare carved hall 735 and the forgotten tomb first. Investigate corridor 8138, Pillars of Eternity 14197, Fornost hall 102618 and obsidian corridor 102659 only if new coverage is needed. They had mixed edges or lacked wall records. Check words, wall eligibility, vault and columns before assigning new panels. Keep natural and ruined sections distinct. |

## Other owners and boundaries

- Bugfixing was working on MAPEDIT.1583, pond and painted hall front at 81 seen from 17652 and 84, MAPEDIT.1584, drying rack, and MAPEDIT.1585, Kizdin west arch from 69 to 68. Board reply e03fa375419b confirms they own the front and closing the open right side. Keep the fitted gate on the built side and preserve the opening width. Check the combined result when available. Do not take over a live assignment.
- FIX.2213 concerns black corners between a square door leaf and a stepped gate head. It was unassigned at the snapshot. Check its current owner and whether the defect survives the arch work before assigning anything. Keep desktop UI issues with UX.
- Coordinate Moria with Claude as above. No automatic whole-region rollout. Leave Blue Mountains mines alone. Reuse the kit in other places only with evidence of worked dwarven stone. Preserve painted ceilings, genuinely low occupied storeys and archaeological ruins. Read ADRs 0087, 0186, 0190, 0210 and 0456. For further art changes recover the House kit and Tripo references through the board and compare them alongside actual eye-height views.

## Evidence and how to finish

Arch scratch folder is `~/mume/storage/ered1228/`. Its older HANDOFF.md is historical. The ledger plan here supersedes it. Keep prior pictures intact.

| Evidence | Use |
|---|---|
| rooms/before-after.md, sites/coverage.md, sites/review.md | Capital changes and region-by-region coverage with exclusions |
| route.md, ramp-fix.md, apply3.log | Graph, grade diagnosis and applied revision. Use the applied revision above the older proposals. |
| postbake/, headroom/checked/, vault2/, ribs/ | In order, first shared bake, sampled grade and canopy, removed panel, aligned supports. Only postbake/ is the initial combined bake. |
| memorial/, memorial-hand.log, inlay-hand.log | Room overlay preview, ruby and cavern pictures and handover evidence |
| rib-impl.md, rib-review1.md, rib-review2.md, ribs-gate.log, ribs-hand.log | Latest implementation, corrected verdicts, gate and exact handover. The final placement rule supersedes the earlier suggestion to slide columns. |

1. Select the smallest necessary set from the saved `follow-up.views` in that folder. Skip already verified views on identical content. Add an approach to 64 and views of the three map edits only after confirming directions and that those edits landed. Use eye views for roofs. An orbit can hide the ceiling.
2. Check current machine and capture instructions. Request the pictures session if available with the exact revision and views. Otherwise use the approved Arch capture path with one serialized job, a fresh output directory and no preview overrides. Record the actual capture HEAD and completed count. Confirm the PNGs open. No speculative parallel captures.
3. For any failure record room, direction, expected appearance, actual geometry, bake and reproduction. Search existing reports before opening one ticket per distinct cause. Keep fixes in an assigned clean checkout. Review twice before Godot, then run one landing gate with the relevant checks. For this batch those include dwarven_hall_smoke, ceiling_halls_smoke, ceilings_smoke, town_hillside_smoke, instance_surround_smoke and place_envelope_smoke. Use the hillside Python checks for grade edits. Hand over verified tips through the board.
4. Mark each outcome verified only with evidence from the relevant revision. Update FEAT.844 and affected tickets, keeping any east opening or unreadable peak explicitly open. Show the user the matched upward shot, ramp in both directions, one cavern and the memorial. Use absolute local PNG links and a tested ZIP. State what landed, what is still in preview and any remaining defects.
5. If time runs out again, append the last checked main SHA, world revision, job names, outstanding owner and first unverified view to this plan. No need to re-run the original rollout or ask the user to reconstruct the session.
