# House Kit handover · Arch · 21 December 2026, 21:03 CET

**Resume with Tharbad release verification only.** The player asked “Finish Tharbad first. Once the freeze is lifted, show me the outside, both water entrances, the sentry house and the mansion. Close the tickets you verify, then move on to Bree-hill.” Latest request was to hand over immediately. No new captures, closures or Bree bake during this handoff. The player liked the idea of the narrow timber crossing at the inn. That experiment stays on its own branch.

## First five minutes

Read workspace and checkout AGENTS.md. On Arch the clean verification checkout is detached at main f8f05de054. Old notes pointing to the wear prototype as the starting checkout are superseded. Run these from the shell.

```bash
cd /home/aza/.codex/worktrees/house-mechanics-1221/mume3d
d=/home/aza/mume/storage/topics/feat-633/review-43
git status -sb
tools/status.py brief --topic="House kit track"
tools/status.py inbox --brief
tools/status.py coordinator status
tools/verifier.sh --status
```

Coordinator beecdb21 held Godot in e4559b1ffbf9. Our request 5314999fc201 received e34b800d0baa promising first clearance between verifier and release player checks. Verifier finished at 21:02:31 with 743 results, overall red. Entrance position and variance are green again. Last inbox check 21:03 still awaiting explicit clearance. Check newer messages before running anything. Wait for explicit clearance even if verifier is idle. Board only. There is no automatic capture job. One serial capture under the lock, no concurrent Godots of our own. Do not start a fresh bake for main proof. Do not use the player's character.

Read [the working order](house-kit-track.md#current-direction) published at ledger 4f0511024a38. One active topic. Keep costs low. Previous DeepSeek batch finished, no new fan-out. Use scoped DeepSeek work if needed later and check it independently. Prefer targeted tests. No merging mixed prototype branches or landing directly on main.

## Tharbad evidence and runbook

Main afb65a4885 carries the L-shaped city. Preserve the western water gate, separate pier, water under the sentry, existing stable position, south approach and the player's decision against additional southern walls. The city follows three cells (247,-173), (248,-173), (247,-174). The old captures in tharbad-win1221r are failure evidence only. Five bed samples could all hit water or the notch and suppress the city, exposing a huge gate. Main 7867ce93a4 adds fallback sampling, with 34 dry samples and 41 placed parts in the actual surface diagnostic. Startup could miss the sentry model and draw a green smial. Main f8f05de054 includes sentry load fix 65e8667b20 and coordinator foliage fix c469145e3d. In verify030rt the entrance position and kit load tests exited zero. Kit load logged fixture errors and 589 checks. Inspect the actual scene before closing anything.

After clearance, use the prepared camera list on the matching build. Record the SHA. Choose a fresh output name if repeated.

```bash
out="$d/tharbad-rt030"
cat "$d/tharbad-final.views"
flock ~/mume/storage/indemma-capture.lock tools/verify_capture.sh "$d/tharbad-final.views" "$out" > "$out.log" 2>&1
tail -20 "$out.log"
```

Inspect originals including errors and missing assets. Show actual captures labelled by build. The list includes both approaches, inlet 11846 west, outlet 11262 east, eye and bank views, sentry, yard and return. Confirm the pictured sides against the room descriptions. Check north and east perimeter, low dark opening suggestion, causeway thickness and water alignment. Decide what remains after seeing the fixed loader. Do not twist the map or add a new gate to answer an old screenshot.

Use the offline navigator if time permits in the cleared window. Check room changes, locked states, errors and return. A skipped probe is unresolved.

```bash
./run.sh --headless --script tools/house_entry_probe.gd -- --map="$PWD/data/map" --entry=11214:east --walk=11737,11603,11602,11603,11737 --walk=11509,11567,11509 > "$d/tharbad-rt030-walk.log" 2>&1
```

- MAPEDIT.1504 sentry. From 11214 east check small stone building, four slits, oak door shut and open, no pointed tower or outdoor hatch. Enter 93651, reveal the hidden descent to 93650, return west. Check interior enclosure.
- MAPEDIT.1505 stray walls. At 11603 check west, south and east at eye level plus overview. Preserve the actual city wall and bend. From 11737 travel west to 11603 then north to 11602 and back. No invented exits.
- MAPEDIT.1511 mansion. Match the original pose at 11509, inspect from 11510 and 11508, enter yard 11567 and return. Check support under the frontage with no daylight. The yard is north and the mansion entrance east of the yard. Inspect the whole room.
- Save evidence paths per ticket and use the fresh review and acceptance workflow in AGENTS.md. Close only verified cases through the ledger. If any fail, record the actual defect and isolate a small fix before leaving Tharbad. Tell the coordinator when the slot is released.

## Ticket accounting and next two steps

[Original 43 reports](house-kit-player-review-1220.md) at ledger 873316365e had three done (1494 hut, 1499 north door, 1515 east frontage), three needs-verification (1486 courtyard, 1504 sentry, 1505 walls) and 37 open. Five open entries are explicitly player accepted (1484–85 Pony and return, 1487 legend home, 1489 stable entry, 1513 bridge fences). Missing closure fields need ledger reconciliation per board b43434db5a30. Do not ask the player to review those again. 35 substantive checks remain across cities. Refresh the ledger before acting. Local ticket-coverage.md predates the latest fixes. Worker patches for 1491 distant ground, 1498 flicker and 1517 fence are unmerged. Fornost 1501 west entrance still needs pictures, preserve its outside appearance. All 17 street profiles had 393 offline checks, matched pictures incomplete. Use street-results.md, complete-walk.txt, streets.views and remaining-two.views under the scratch directory.

1. Bree-hill after Tharbad. Local fix/bree-hill-1221 at da6d61699c. FEAT.689 terrain and FEAT.633 homes. Grade dry run 76 rooms, peak 8.7 to 11.8 m, 30 cm threshold maintained. See hill-grade-preview.json, hill-port-smoke.txt and hill-port-tests.txt. Review docs/manual/map-edits.md on the branch. Check existing bree_hill_1129.json offsets and apply tools/place_by_hand/bree_hill_grade.json through the map workflow with the coordinator. Branch alone does not apply the grade. Arrange one shared bake. Walk 117090 via 117672 east to 117673 and back. Check both doors, terrain continuity, turf, cutaways, upper and lower routes, Pony reverse view and MAPEDIT.1486 courtyard return.
2. Bree miniature after grade. Local fix/bree-miniature-1221 at 2956ba0404. FEAT.691 fit, MAPEDIT.1477 placement, FIX.773 crossings. Check both roads, gate, hedge, dykes, walls and bridges. Reject old plus new icons together or visible grey plinth. Keep old representation until proved. Neither Bree branch was on main at handoff.

## Parked experiments and longer programme

Local proto/tharbad-roofs-1221 at 1933f5f3a4 includes art commit 524580ab48. Remote earlier checkpoint 2a816f0ce5 lacks later work. Preserve local refs. Do not land the old feat/kit-fornost-wear-1221 at ed272faa16 wholesale. Main b8003c82d8 deliberately reverted blanket crown replacement to preserve the inn. The prototype is separate from verifying the release.

Read inn-roofs.md and inn-roofs.views in scratch. Keep west loop 11579/11581/11582/11584, hatch down to 11580, east 11583 over Illusionist, tower cap 11586 over 11491. Two oak beams span 16 m between eaves, about 0.91 m together. Check bearings and plausible support from below, sightlines and foot contact in both directions. The player liked the idea. It is an interpretation of CLIMB. Air rooms 11585/11587/11588 must stay unsupported. Confirm falls west to 11529, east river 11846 and north 12063, plus lower falls. Early geometry passed three Python fixtures and 588 synthetic checks. No actual playable demonstration yet. After clearance on a separate prototype checkout, import, check house_face.gdshader UID and compilation, preview edges and sides for Tharbad, point MUME_WORLD_FINE at preview, then try the probe route 11584,11579,11581,11582,11583,11586,11583,11582,11584 and capture inn-roofs.views. Test climbs down separately. Main probe lacks the prototype vertical change.

The art pass touches smial.gd, map_roof.gd and room_ceiling.gd and can conflict with the hill branch. Isolate changes before reuse. Scanned material and geometry work remains unverified. Player rejected plastic green/yellow smials, thin turf, low detail and default stone ceilings. Judge in game before marking improved.

Follow the track after the quick closures. Inventory ordinary exteriors and all interiors separately, including standalone, instance, multi-storey and custom shapes. Then finish the roof work and regional families. Khuzur has a two-room exterior, Blue Mountains studies and columns are partial, no broad elven or dwarven rollout. Regional sites, underground scale, lighting, texture and street reminders are in the track. Preserve special and orcish exceptions until proved. The 317-building survey with 67 flags is a starting sample, not proof of readiness.
