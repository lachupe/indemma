---
status: current
checked: 2026-12-28
---
# House kit follow-up · 28 December 2026, 21:15 CET

## First thing after the pause

**Show the player the route through Rivendell, from the painted entrance arch up to the glass observatory.** Check the installed world and the existing capture job before starting anything expensive. The other immediate commitment is the Blue Mountains marble stair. The code and hand placements for both are pushed, reviewed, gated and handed over. Neither was on main at this checkpoint. No user decision is pending.

The design direction is the user's “I'd plan staricases in, as in actual buildings. Play around with the layout to place them, make sure they have their say in the architecture”. Judge the approach, climb, landing, view back and destination together. Keep the route legible with the HUD hidden. Preserve the actual exits, guards, special door rules and authored room positions.

### Recover the current state

1. On Arch start in the client repo. Read its AGENTS.md, run the brief, check the board and check main. Only read the named evidence folders. If a handover has been superseded, use the newer evidence. From the laptop run these checks on Arch.
2. Read the plan and the latest ticket briefs. Do not start a second worker on a handed-over ticket. Check the real state of the package before treating the dated notes below as current.
3. Distinguish the pushed branch, the landed source, the installed world and the final visual inspection. Each needs its own proof. An empty inbox or a green test run does not establish a landing.

```bash
cd ~/mume/mume3d
tools/status.py brief
tools/status.py brief --topic="House kit track"
tools/status.py inbox --brief
tools/status.py coordinator status
tools/status.py service status
for id in MAPEDIT.1586 FIX.2216 FIX.2217 FIX.2218; do tools/status.py brief "$id"; done
git status -sb
git fetch -q origin main
git log -1 --oneline origin/main
git branch -r --contains c1ebf98311
git branch -r --contains 259ba8389f
d=../storage/topics/elven-stairs-28
tail -n 8 ../storage/jobs/rv-observatory-walk28.log
ls -l "$d/walk"
```

Look for origin/main in each containment result. If the coordinator used different commit IDs, compare the actual source, both placement specs and generated room entries before asking anyone to merge. Check the board for replies first. Automatic coordinator dispatch was disabled at the checkpoint. The coordinator owns landing and packaging.

### What is already delivered to the coordinator

| Work | Pushed branch and tip | Evidence on Arch, relative to storage/topics/elven-stairs-28 |
|---|---|---|
| FIX.2216 · leaf rails, finials, tread inlays and ornate timber treatment | integration/elven-stairs-28 at 7e06bd631f | first.md, fresh.md, filigree.md, preview/ |
| MAPEDIT.1586 · return stair through the white gallery | mapedit/rv-hall-28 at c1ebf983118a8a744ac4fb8ec0b6d84b332cbd17 | hall.png, placements.md, sizing.md, hallfirst.md, hallfresh.md, check.log, written.log, hallpython.log, hand.log |
| FIX.2217 · broad engraved Blue Mountains flights and supported turn | fix/blue-marble-28 at 259ba8389f31ce5c25b3243f624da8bb016f13bb | blueplan.png, marble.md, bluefirst.md, bluefresh.md, bluecheck.log, blueafter.log, bluewritten.log, bluepython.log, bluehand.log |
| FIX.2218 · observatory roof GPU readback | Open investigation | preview/run2/godot.log around line 1482 |

The Blue Mountains tip contains the Rivendell tip. Together they include integration/rv-stairs-1228, fix/rv-light-28, integration/rv-groves-28 and integration/elven-stairs-28. Avoid duplicate cherry-picks. The two clean working branches at handover were in mume3d-rv-hall-28 and mume3d-blue-marble-28. Inspect status and current ownership before touching either. Keep the user's checkout and unrelated files intact.

Board requests to Bake were b6aac126a3f4 for the Rivendell hall, b39cc53b9fe6 reserving the Rivendell capture for Arch, and 6ed66557d7ab for the combined tip and Blue Mountains views. If held, address the reported blocker with the coordinator. If the handover is missing, verify remote SHA and gate evidence before sending one targeted request. Use the existing hand.log or bluehand.log for the exact gate line. No release or extra bake was started by this session.

Rivendell passed 49 Python tests and 9 landing checks. Blue Mountains passed 54 Python tests and 9 landing checks. The suites overlap. Gate logs live under storage/jobs as rv-hall-gate28.log and blue-marble-gate28.log. Both branches need a world bake. A changed tip needs its own review and gate under the current workflow.

## 1. Deliver the entrance-to-observatory walk

The local Arch job **rv-observatory-walk28** was waiting at the checkpoint. It polls every five minutes. It requires the Rivendell placement spec in the installed checkout's HEAD and all four matching full stair ends in data/world/ways.json.gz. It waits for the package, requests an exclusive rendering slot and runs one off-screen 1280 × 800 batch at clear noon. It checks the SHA and placements again before publishing the ten PNGs, verified.sha and complete.png. The viewer is a sequence of stills with play and arrow controls. It refreshes while waiting. The job does not send the user a chat message or perform visual acceptance.

- Open storage/topics/elven-stairs-28/walk/index.html. If complete.png exists, check verified.sha and all ten files, then inspect the frames before showing them. A completed job can still have a bad camera.
- Read walk/route.txt and the matching walk/frames-REV/run/godot.log. Check for script errors, missing meshes, black panels, camera clipping and GPU readback. The ten named views below are the delivery order.
- Show the player the walkthrough link and a few representative actual pictures in chat, with the build identified. Say what worked and what still looks wrong. The earlier preview/ images show the old positions. The plan drawing hall.png is option 02, not a game screenshot.

| Frames | What the player should see | Reject if |
|---|---|---|
| 01-arch, 02-enter | 8036 east at 90°, pitch 0.11, then 8037 through the painted entrance. Keep the silver plaque, daylight, columns and view to the courtyard readable. | A black underside, a blocked centre, a floating slab or the wrong doorway dominates. |
| 03-foot, 04-first | Turn left in 8037. Find the first northbound flight without an arrow. Look for an inviting first step, connected newels and open leaf tracery. | A blank stair side faces the approach, the arch pier intersects the tread or the route to the field is pinched. |
| 05-landing, 06-cross | Look back from 8050 and cross the white gallery. The two flight mouths share a landing. The white arch lies north, carpeted hall east and terrace south. | A rail crosses a doorway, the turn is hidden, the walk leads into a well, or both stair meshes draw through each other. |
| 07-return, 08-up | Find the second stair on the opposite side and climb south. Check the ribbed ceiling, opening, treads, rail terminations and apparent head clearance. | The stair vanishes, strikes the ceiling, appears to end in midair or demands a walk back around the well. |
| 09-arrive, 10-dome | In 8058 look down at the landing, then up into the glass dome. Verify a believable floor, visible route back, daylight and the underside of the dome. | The camera is in a wall, the opening is a dark rectangle without steps or the dome appears unsupported. |

**Recovery if the page is still waiting.** Check the installed checkout and world with the following commands. Exit 0 from ready.py means the placement condition passed. If it returns 1, check whether the bake is old, incomplete or deliberately revised. Inspect real values before changing the condition. Never substitute old images.

```bash
cd ~/mume/mume3d
d=../storage/topics/elven-stairs-28
git rev-parse HEAD
git cat-file -e HEAD:tools/place_by_hand/mapedit_1586_rivendell_stair_hall.json
python3 "$d/walk/ready.py" data/world/ways.json.gz
ls -l ../storage/jobs/rv-observatory-walk28.*
tail -n 12 ../storage/jobs/rv-observatory-walk28.log
python3 - <<'PY'
import gzip, json
with gzip.open('data/world/ways.json.gz') as source:
    ends = json.load(source)['ends']
for room in ('8037','8050','8058','8060','103174','18058','44','51','52'):
    for side, row in ends.get(room, {}).items():
        print(room, side, *(row.get(k) for k in ('far','at','facing','size','reach','arrow','placed_by')))
PY
```

If Arch rebooted or the job died, check the job status, lock holder and output before restarting. The mere presence of watch.lock does not prove a running process. Check tools/machine.sh --show and ensure no other capture is running. If the script is present, the job is gone and the pictures are incomplete, use a fresh job name and a waiter. Run these commands from the client repo on Arch.

```bash
d=../storage/topics/elven-stairs-28
name="rv-observatory-retry-$(date +%Y%m%d-%H%M)"
tools/job.sh start "$name" -- bash "$(realpath "$d/walk/watch.sh")"
tools/wait_for.sh "$name"
```

If a complete set exists but has bad angles, preserve it and capture only the failed views into a new folder. The script skips a completed set. Never launch competing captures. If the original scratch folder is unavailable, reconstruct the route below in the capture console on the correct installed build. Keep the result off screen. The first earlier capture timed out during shader warm-up under memory pressure. The exclusive retry with a 2200-second timeout completed.

```text
#hour 12.5
#weather clear
#hud hide
#grid off
#doors shut
#view 01-arch:8036:eyes:90:0.11
#view 02-enter:8037:outside:west:4.8
#view 03-foot:8037:eyes:325:0.25
#view 04-first:8037:way:up
#view 05-landing:8050:way:down
#view 06-cross:8050:outside:west:3:-0.65
#view 07-return:8050:eyes:140:0.16
#view 08-up:8050:way:up
#view 09-arrive:8058:way:down
#view 10-dome:8058:eyes:315:0.72
```

### Confirm the dimensions and movement

The following values are the authored **room-local** east and north coordinates. Apply room scale before assessing overlap. The entrance spans one cell, the gallery one by two and the observatory two by two. The gallery centre is 8 m north of the entrance. The dome centre is 8 m east of the gallery. Each stair rises 4.6 m over a 5.6 m run, with 2.4 m overall width and about 1.76 m between cheeks.

| Way | Local centre | Facing | Destination |
|---|---|---|---|
| 8037 up | −3, 4.30 | 180° | 8050 |
| 8050 down | −3, −1.85 | 180° | 8037 |
| 8050 up | 3, −1.85 | 0° | 8058 |
| 8058 down | −2.50, −1.85 | 0° | 8050 |

In entrance coordinates the two approaches on the gallery are at east −3 and +3, both north 7.35. The aisle is 3.6 m wide, about 3.3 m including the cut margin. Check actual arrivals in both directions, including whether the player faces the onward route. Stills alone cannot prove movement. Use an offline route or approved test setup, never the user's live character while away.

If a stair falls back to the old size, compare tools/place_by_hand/mapedit_1586_rivendell_stair_hall.json, data/overlays/layout_hand.json, the Python and GDScript placement validators, bake/ways/placed_ways.py, way_encode.py and the packed ends before changing the renderer. If the packed ends are correct, inspect WayShape, RoomAnchors, KitStair, RoomWaysBuilder, RoomPlinths and MapWindow.sync_hillside_stairs. The descent reserves 0.30 m at its lip. Check top and bottom alignment before changing the rise or room positions.

## 2. Verify the Blue Mountains marble staircase

Check the pictures requested through Bake before scheduling more. If missing, use one batch on the new world from the Broad Tunnel approach, the stair foot and top in 18058, the guarded descent in Fortune's Delving 44 and the ordinary 51/52 stair. See blueplan.png for the two floor plans.

- 18058 up is centred at 4.2, 0, facing 0°, width 3.6 m and run 6.9 m. From the west turn south in the east bay. Look for paired angular cuts at the riser edges and tread markings. Both streams of traffic should fit in the 2.96 m clear width.
- The high vault exposed the first design ending in air. The correction at a75b205b94 adds a masonry podium extending 2.45 m past the flight, a stepped lintel and a shadowed east return. Check support under the last tread, headroom under the vault rib and clearance from the two armour displays, torches and banners. Inspect from the side as well as head-on.
- 44 down is centred at 0, 4.2, facing 270°, width 3.6 m and run 7.2 m including the 0.30 m lip. The upper flight opens east. Keep the guard, etched sign, east exit and hidden west metal gate legible according to discovery. Confirm the opening leaves the middle lane clear.
- Both ends use 23 rises of 0.20 m and 0.30 m going. The ordinary Dum Khazdul and Ironworks pair 51/52 stays at 1.8 m wide, aligned and free of ceremonial engraving. Check whether any other broad intact dwarven stair now receives inappropriate ornament.
- **Known limitation.** This is a screened transition, not a continuous stair mesh across the entire distance. The room centres differ by 32 m east and 16 m south. MAPEDIT.798 preserves the earlier requested northward move of 18058. The full placement check still reports two non-meeting exits, one in each direction of this same pre-existing pair. Drift is zero. Only the two way placements changed. Never report a completely clean geometry check. If the screen is unconvincing, first improve the landing or sightline. Any proposal to move the rooms needs the before/after neighbourhood and the user's decision.

## 3. Resolve failures and close with proof

1. For FIX.2218, inspect the new 8050 → 8058 log for READBACK shown mesh. The previous occurrence was in SightCone.Model.covers called by MapRoof.front_blocks during roof fading. Identify the specific mesh and its producer, then keep the CPU arrays when it is made. Do not silence the warning or assume the stair itself caused it. Check fading, the dome and the stairs again on that route.
2. For each visible failure record room, approach, build, expected result from the description and one image. Search board and ticket history before opening another ticket. Mark pickups in progress. Give each independent worker a bounded task and its own checkout. Keep source edits, map edits and visual proof associated with their actual revision.
3. Preserve the current hand placements via tools/place_by_hand.py. Keep unrelated work intact. For fixes use the current project review, test and handover process. Check both validators for any placement schema change. Relevant tests include kit_stair_smoke, way_placement_smoke, elven_lids_map_smoke, lighting_smoke and Python suites test_overlay_check, test_specs_apply, test_way_slots and test_family_parts.DwarvenStairs. Use fresh reviews before Godot, and one landing gate on the final tip. Do not repeat the successful gates just to resume.
4. Record the landed SHA, installed package, actual images and omissions in the ledger. Only close after the acceptance criteria are met. If pictures show a failed outcome, leave the ticket open or reopen it. Send the user the walk even if it reveals defects and explain what remains.

## 4. Finish the city pass in order

**Rivendell comes first.** After the promised walk, use the same installed build to check the visitor's longer route. Reuse the earlier evidence in storage/topics/rivendell-final-1228, especially Rivendell-NB5.html, Rivendell-valley.html and Gallery-entry-x.html, as comparisons only.

- From the High Moors and the southern descent, check the relative depth outside and inside the instance, legible descending steps, green valley sides down to the water, waterfalls, rapids, bridge silhouette and the main house as the visual destination. Check the dome's arches and foundations from the valley. Keep foliage off the walking line and important sightlines. Re-measure rendering cost on matching cameras if density changes.
- Through the entrance, check painted arch, ceiling, daylight, stone surfaces, murals, roof contact, overhangs, window and wall variety. Preserve slender Elven details. Check Fountain Square 8007 with its open centre and upper floors around the perimeter, as described. Check the Cleric and Mage Guild approaches from both levels.
- Check the Private Stair 8060 and Private Hallway 103174. Preserve timber, carving, the guard and the existing arrow-only upper end unless the route is separately redesigned. Keep legendhome doors visible only from the side owning the exit. On the vineyard path distinguish the little house north from the uphill path. Keep the western hillside paths staggered and the Bruinen ledge doorway opening into a short passage fading into shadow.
- Reconcile the 27 December ticket list in the House kit track plan with current main and the latest bake before repeating work. The old NB3 hold is historical. Check any remaining northern lanes, temple approaches, garden terrace and pavilion routes against their descriptions.

**Then Fornost, Tharbad and the Vale.** Check current leads and existing work on the board first. For each, compare the actual built result with room descriptions and lore. Trace an arrival, the main landmark, a vertical connection, an interior and the reverse view. Inspect terrain, walls, roofs and local ornament together. Let pickup workers retain the small outside huts. Preserve the separate Bree Sorcerer's Tower and specialist building work, and verify existing ownership before assigning anything.

**Keep other commitments separate.** Reconcile remaining Elven sites, Amanrandil's marble temple, Ost-in-Edhil, and the seven approved paintings with lore and portal, zone and local-room access against their current owners. Do not assume completion or regenerate approved art. Moria remains study preparation only. Do not push Moria work, start a paid study or spend credits as part of this restart. No action by the user is needed just to resume the stair work.
