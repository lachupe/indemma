---
status: current
checked: 2026-12-30
---
# House kit track — one building from the approach to the interior

Goal 8 in [the goals](goals.md). The user made this one track on 2026-12-18. On 2026-12-21 they
reaffirmed the worldwide repair of ordinary buildings and the exterior miniature as core outcomes.
Use [ADR 0448](../adr/0448-track-the-player-outcome-from-discussion-through-review.md) at every checkpoint
and [ADR 0449](../adr/0449-settlement-studies-prove-relationships-across-views.md) for settlement evidence.

## Architecture and implementation, 30 December 2026

The user directed “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!”

The lead owns design, decisions, interfaces, review and handover. House kit workers implement all game changes, including corrections and integration edits. Give each worker a written scope, the exact request, owned files, dependencies, before and after, acceptance tests, required views and stop conditions. Review the actual diff and measurements. Send defects back to the worker. A fresh independent review and matched visual checks still apply.

The active Rivendell pair is [the lower vineyard cottage and stair](../tasks/backlog/mapedits/MAPEDIT.1799.md) and [the upper return and hut](../tasks/backlog/mapedits/MAPEDIT.1800.md). Arch House kit owns the home frontages and keeps the existing cottage. The route worker owns the two stair flights and the winding lane. Keep one reciprocal UP/DOWN connection. The lead checks their shared boundary before integration. See the Arch work order in `storage/topics/rv-outdoor-28/dec30/vineyard/execution.md`. The ongoing worldwide inventory and Rivendell walk remain in scope.

## Current priority, 29 December 2026

The user asked to “switch all sides”. Continue [worldwide side replacement and inventory](house-kit-inventory-1229.md)
under [FIX.2246, retiring old wall kits](../tasks/backlog/fixes/FIX.2246.md). Check every exterior, shared edge,
interior and upper floor. Keep low walls and eaves as a separate follow-up through zero, including any outside the
site register. Continue the Rivendell walk when the bake lands. Use the recount to direct conversion work ahead
of further cosmetic passes. Keep existing holds on Moria layout work and Ost-in-Edhil edits.

## Previous check, 28 December 2026

[Follow-up plan and capture recovery](house-kit-stairs-1228.md). First show the entrance arch to observatory walk
on the new Rivendell bake (MAPEDIT.1586 and FIX.2216), then verify the Blue Mountains marble stair and its
screened landing (FIX.2217). Check the observatory roof readback (FIX.2218). The earlier NB3 hold is historical.
The track continues with Rivendell first, then Fornost, Tharbad and the Vale. Moria stays at study preparation.

## Roadmap, 24 December 2026 (the user; wins over every older order in this file)

The user: "Start 2 parallel sessions on lorien city and vale city (near beorn)"; "one more session on the dol guldurs settlement!";
"This would cover all outside cities I think. There are some bigger places, still. Some towers and forts. Add them to the track.
Otherwise, next big thing after outside cities is the blue mountains and dwarven kit, then all dwarf places and moria. And the same
time in parallel - all houses and buildings in the outer world." Several places may be in work at once now, each with its own worktree.
Every place goes the same way: read and look, plan, one sample the user sees, build, review, bake, look in the game.

| Stage | Places | State on 24 December |
|---|---|---|
| 1. Outside cities | Fornost, both Grey Havens, Rivendell, Bree | In the bake of 24 December (package nb1233). After it: home roofs MAPEDIT.1444, inside walls FEAT.743. Then the bake after: Rivendell's one look FEAT.748 |
| | Tharbad (FEAT.633) | In work: city wall, gate tower, street fronts, landing. Then south gate, mansion and Golden Knife, the inn's roof walk |
| | Caras Galadhon in Lórien (FEAT.751), the Beorning village in the Vale (FEAT.752), the orc camp before Dol Guldur (FEAT.753) | Study, plan and sample in work |
| | Not in the user's list, found by the count of 24 December: Hobbiton and the Shire villages, Michel Delving, Greenholm, the elven village 1585, the ruins of Ost-in-Edhil, the villages 5280 and 9191, Dunland's settlements, Carn Dûm in Angmar | Not started. Proposal: hobbit and small villages with stage 4, Ost-in-Edhil and Carn Dûm with stage 2 |
| | Each city's miniature on the open map (FEAT.691; the user, 24 December: "What about the cities miniatures outside? walls, buildings?") | Bree: its own 47 houses on their hill inside the hedge. Still old: Fornost and Tharbad (put together from general town pieces), Grey Havens, Caras Galadhon and Ost-in-Edhil (one bought model each), Rivendell (general parts, FEAT.733), the Beorning village and the orc camp (stock icon). Every city gets Bree's way: its real houses and its real wall, gates and towers, small. Fornost first, once its houses are on main; each next city as the last step of its own work |
| 2. Towers and forts | Rohan's North Tower and South Fort 18806-18819; the castle on the road to Tharbad 11426-11449; the castle on the Old East Road 5045-5047; Dunland's fortress and watchtowers 14350-14424, 18176; the Fortress in the Plains 9176-9181; Elostirion and the White Towers 1191, 1494; the tower hall in the Tower Hills 112901; Weathertop's ruins 5108, 17758-17760; the black towers 117249-117251, 117448-117452; the Trollshaws fortress 6561 and tower 17770; the orc outposts 114103-114115, 114357, 111710-111721, 112240-112256; the Ranger Outpost 2163; the Redhorn watchtower 15333; the ruined keeps 4574, 66711, 116454, 101155; single watchtowers | Not started. On the castle and tower parts of FEAT.652, orc places on the orc parts of FEAT.753. A ruin stays a ruin. First step: one table of all towers and forts, large ones first |
| 3. Dwarves | The Blue Mountains and the dwarven kit first; then every dwarf place (Khuzur, the Lhun Valley guard tower and outposts, the small sites); then Moria | After stage 1. The old cave kit walls (part of FEAT.399, handed over by Graphics on the user's word: "this would be its next topic after all the cities") and FEAT.104's underground scale belong here |
| 4. In parallel with stages 2 and 3 | All houses and buildings in the outer world: farms, inns, huts, mills, barns, hobbit homes (FEAT.692, FEAT.690, FIX.1293) | Starts when stage 1's cities are handed over. By building type, with counts of done, fallback and exception |

Shared with others: the low wall of round stones (`drystone_wall`) is replaced by Graphics (FIX.1632); House kit names its look in cities
and the post and beam parts at gates. Count behind this table: `<storage>/topics/feat-633/review-43/claude-1221/places-census-1224.txt`
(clusters of CITY and INDOORS rooms by map distance, towers and forts by room name; not every room was read).

## The user's decisions, 21 December 2026, late evening

They follow the reviews in `<storage>/topics/feat-633/review-43/claude-1221/README.md` and win over older text below.

"About ten different systems draw houses today. This is actually quite scary". Order: "I want you to start a subsession on each of the main goals: fix the rest of the issues, finish tharbad, bree, fornost, dwarven and elven kits, replacing the buildings everywhere."

1. Parts modelled in Blender by us: "YES, please. At least as standins, this for sure works better then procedural parts."
2. Bree paint, calm lime plaster with strong colour on doors and shutters unless the words name one: "Ok".
3. Textures: "Ok, feel free to get and CC0 materials you need. Consider performance, but otherwise get the job done first." Generated images only for signs, carving and ornament.
4. Tharbad's south-west cell as an open quay without walls: "Sounds correct, actually."
5. Tharbad's west entrance: "for simplicity, yes. It looks silly, still, But keep it".
6. "Currently the entrances are covered by a closed irongate. But thelead into a room and in that second room there is the gate. So i would remove the irongate and leave the entrance "open", with the usual cave entrace - this dark pathway in with some shades of gray, but nothing concrete".

Reading of 5 and 6 together (House kit lead): the map has open ways at 11846 west and 11262 east, and the doors stand one room further in, at 11591 west and 11599 east. Both outside grilles go and a dark open mouth stands in their place. The west entrance keeps its place and stays simple: no portal building, no walls.

## Current direction

### First visit to Rivendell, 27 December 2026

The user prioritised Rivendell, then Fornost, Tharbad and the Vale. Use our own workers on the towns.
Other pickup workers handle the small huts outside. This order supersedes the wider town audit.

Within the outside cities, finish the route the user wants to see first. A newcomer should recognise the main
house on the approach from the valley, cross the Bruinen and know which way to go at the courtyard.
Follow the room descriptions. The upper floor covers the perimeter and leaves Fountain Square open to the sky.
Keep both guilds reachable. Check the glass observatory from inside and the north entrance from both sides.

- MAPEDIT.1567 and MAPEDIT.1571 carry the descent and guild layout. The second build includes af5d8bb0da.
  The four path seams match in the hand data. Visual acceptance waits for the combined world.
- MAPEDIT.1570 checks the south arch from 105225 alongside the wall repair in FIX.1992.
  MAPEDIT.1569 must align the opening between the two bushes with the rising garden path.
  MAPEDIT.1568 must leave the uphill way clear of both vineyard doors.
- MAPEDIT.1566 needs the High Moors compass paths distinguished from conditional entry by command.
  Preserve the town anchor and verify entry destinations before changing the map.
- Record pickup on each map edit when starting, including reports found while working on a related bug.
  Use the seven town studies for comparison and judge each city from its integrated walk.
  The remaining roofs, entrances and wall reports stay open until individually checked.

### Earlier release references

[Resume from the 21 December evening handover](house-kit-handover-1221.md) for the release checks, commands and branch inventory.

**Outcome.** From either approach a player recognises the place, reaches one entrance on supported ground,
uses the actual door, sees the matching interior and returns to the same building. Prove the automatic rule
on ordinary isolated buildings and a town. Keep the existing exterior where replacement remains unproved.
Keep Fornost's outside entrance, Tharbad's stable over the river and the accepted south gatehouse silhouette.

**One topic at a time, 21 December evening (lifted by the user on 24 December, see the roadmap above).** Then only step 1 was active. The House Kit lead owns the queue,
the coordinator owns releases. Existing in-progress tickets record work already started. They do not
authorise parallel work. Add new suggestions to the relevant row. At each stop record the tested build,
screenshots, walk result and ticket disposition, obtain the required review, update the board and choose
one next step. If blocked, record the dependency. Keep prototypes separate from release evidence.

### Finish what is close

1. **Tharbad on main — MAPEDIT.1504 sentry and .1505 stray walls.** The L footprint and water work
   landed at `afb65a4885`. Sampling only water or the notch could suppress the whole city and show the
   fallback gate. The bed fix at `7867ce93a4` placed 41 parts on three cells in the surface check.
   Startup could also substitute a smial for the sentry. The loader fix is in `f8f05de054`.
   Earlier pictures show both failures. Wait for explicit coordinator clearance after verify030rt.
   Run kit load and entrance smoke checks, then capture both approaches, west inlet 11846, east outlet
   11262, causeway, north and east walls, and 11214 east through the oak door into 93651. Verify
   open, shut, hidden descent to 93650 and return. Water passes under the house. Keep the pier separate,
   west gate in place, approved stable and southern approach, no extra southern walls. Check mansion
   .1511 on the same build. Decide whether a lower dark opening or wall repairs remain after seeing it.
2. **Bree-hill — FEAT.689 ground and FEAT.633 homes.** Branch `fix/bree-hill-1221` at `da6d61699c`
   has a 76-room dry run, peak 8.7 to 11.8 m. Apply the grade spec and bake through the coordinator.
   Walk 117090 via 117672 to 117673 and back. Check both doors, separate cutaways, upper and lower
   routes, continuous hillside over the homes and reverse view to the Pony. Verify .1486 courtyard
   entry and return on that build. A higher hill alone cannot settle the smial art complaint.
3. **Bree outside — FEAT.691 fit, MAPEDIT.1477 placement and FIX.773 crossings.** Branch
   `fix/bree-miniature-1221` at `2956ba0404` awaits the baked hill comparison. From both roads and
   on return show one enclosure, gate, hedge, dykes, walls and bridges on supported ground. Reject
   duplicate icons, grey plinths and broken crossings. Keep the prior representation until it fits.
4. **Remaining player defects, one location per pass.** Reuse current evidence first. Check Fornost
   west .1501 without changing its outside entrance. All 17 street profiles have offline walking and
   doorway probes (393 checks). Complete the missing matched alley views across all three cities.
   Check clear door swings, centred walking, lamps off paths, paving and city wall gaps. Record exceptions
   for bridges and embankments. Reproduce distant ground .1491, flicker .1498 and fence .1517 before
   using any worker patches. Keep unresolved cases individually visible in the linked review.

### Worldwide replacement and regional work

The order of these rows follows the roadmap of 24 December above. The completion tests below still hold.

| Order | Topic and completion test |
|---|---|
| 5 | **All ordinary exteriors** — FEAT.692 coverage, FEAT.690 audit, FIX.1293 foundations. Inventory actual old and new owners inside instances and outside. Start with shed 118155, cabin 118164, cottage 110305 and a clean control. Use one level socket, basement, threshold and building plan. Test slopes, distance, door swings and return. Expand by building type with counts of conversions, fallbacks and exceptions. |
| 6 | **All interiors** — track separately under FEAT.692. Inventory internal walls, ceilings and partitions including custom footprints, upper storeys, courtyards, stables and standalone rooms. Match the same openings on both sides. Prove furniture clearance, cutaways, timber ceilings where appropriate, stairs and falls. Retire each legacy path only at zero missing or double-owned spans and zero unexplained fallbacks. Preserve non-house uses and separately account for special and orcish places. |
| 7 | **Tharbad roofs and finish** — keep `proto/tharbad-roofs-1221` separate. Main reverted the blanket roof swap at `b8003c82d8`. Preserve four western roofs, prove the eastern crossing and the cap over Old Tower 11491. Walk both ways, check every fall and leave air rooms unsupported. Early geometry probes passed. Local checkpoint `1933f5f3a4` includes unverified material, smial and ceiling work. Import and test separately. Compare scanned timber, masonry and slate at player distance, roof wear, joints, windows and lighting by day and night. Check smoke, wind and frame cost before reuse. |
| 8 | **Elven settlements** — FEAT.652 family parts. Revisit each study against terrain and routes. Prove Harlond then Forlond, Rivendell and Lórien individually, from outside through interior and back. Give Rivendell a separate valley fit test before changing its miniature. No citywide conversion demonstrated. |
| 9 | **Dwarven places** — Khuzur has a two-room exterior on main (`6375b05e94`). Blue Mountains studies and column experiments remain partial. Prove halls, ceilings, side columns and scale there, then Moria stairs, landings and doors, the crazed dwarf site, Dunland, Ancient Broken Road caves and the remaining small sites from a census. Resume FEAT.104 underground scale after the kit comparison is possible. |

### December player reports

[43 reports, MAPEDIT.1477–1519](house-kit-player-review-1220.md) at ledger `873316365e`.
Three done (.1494 east hut, .1499 north door, .1515 east frontage), three awaiting verification
(.1486 courtyard, .1504 sentry, .1505 walls), 37 open. Five open records have explicit player
acceptance (.1484–1485 Pony entrance and return, .1487 legend home, .1489 stable entry, .1513 bridge
fences). Reconcile their missing closure fields through the ledger without requesting another player
review. That leaves **35 substantive checks**, including the three awaiting verification. Worker triage
is complete. A diagnostic or scratch patch alone does not close a report.

**Evidence.** Main a6577f6e0f includes the shared wall, footing, threshold and floor changes. The 452 door
checks covered selected routes. They cannot establish worldwide readiness. The pre-release survey of 317
open-world buildings flagged 67 for inspection, including 26 single-room house, farm or hut candidates.
Familiar names can hide exceptional sites. Confirm each actual rendering path before migration.
The 2026-12-21 prototype and release are separate. See the latest topic handover for proof and holds.

**Resume after discussion.** Keep proposals for more decoration and new family rollouts linked under
the relevant track section. An unanswered visual question stays open. Do not restart from the lab sequence.

## Prototype roadmap

The user approved one track on 2026-12-20. “Try to push on this - try to avoid long bakes, long test runs etc.”
[ADR 0439](../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The older lab sequence below records the design history. This earlier sequence is historical. Follow Current direction above.

| Order | Work and evidence required to advance |
|---|---|
| 1 | [FIX.1291](../tasks/backlog/fixes/FIX.1291.md) Trace the Small House rear wall through the final scene. Separate soil, lining and upper neighbour. Exercise both faces and the Pony and stable arches. |
| 2 | [FIX.1292](../tasks/backlog/fixes/FIX.1292.md) Match each computed plot to its actual walls, ways and roof. Include Hummock Lane, special homes, open yards, half plots and explicit joined rooms. |
| 3 | [FEAT.689](../tasks/backlog/features/FEAT.689.md) Join outdoor instance surfaces. Start at the Bree yard and street, then measure gate and ditch transitions. |
| 4 | [FIX.1293](../tasks/backlog/fixes/FIX.1293.md) Seat foundations, approaches and special structures against those measurements. Recheck West Gate. |
| Throughout | [FEAT.690](../tasks/backlog/features/FEAT.690.md) Turn each measured failure into a repeatable local inspection with positive and negative controls. Check changed fixtures first against the existing bake. Reserve broad tests and matched captures for milestones. |
| User checkpoint | Show Bree exterior, entry, interior, exit and return at the same camera. Include remaining failures. Keep all game changes local until the user checks again. |
| After clearance | Validate bridges, gates and defensive walls in Tharbad. Check half plots and real openings inside Fornost while preserving its exterior. Finish room-specific linings, exterior wear, timber detail and consistent variation with FIX.1231, FIX.1234 and FIX.1235. |
| Parallel investigation | [FEAT.691](../tasks/backlog/features/FEAT.691.md) exterior fit and [FEAT.692](../tasks/backlog/features/FEAT.692.md) worldwide coverage follow the current direction above. Rivendell needs separate terrain proof. |

### Engine work, 2026-12-20

The user clarified that duplicate decisions about a building are the root cause. Work across the following steps for each change. Keep location reports as regression cases on this track.

1. Choose one footprint per storey from the layout. Carry its position and scale to the model. Check the named miniature against its actual room and preserve the original aspect ratio. Keep hands, stacked rooms and open yards distinct.
2. Resolve a real way from the side record. An entrance model can own a door only when the model actually draws it. The wall stage reserves and seats regular leaves. Pass the same opening to the kit for the jambs, threshold, hinge and moving pieces. A kit entrance must never be merged into static cladding.
3. Read room ground and active instance terrain together. Share the bridge bed classification. Measure ground at the way and wall contact before accepting finishes or model details.
4. Use the offline commands to close, attempt passage, open, cross, close from the opposite side, reopen and return. Check state, geometry and blocking. Keep the exterior model and room copy synchronized across frame changes. Use `tools/house_entry_probe.gd` with `--entry=ROOM:DIRECTION` after the map argument for an unlocked reciprocal door. The default sample includes two building types, a gate and a separate interior frame.
5. Seat the roof before room streaming. The loaded layout validates the relative plot offsets, level, floor, frame and ownership. Each accepted storey supplies its rooms and finishes together. Each room and roof share one read-only set of wall measurements. For a planned storey the common floor and authored height set all panels, partitions and roof bearings. Keep the terrain measurements for the foundation and retaining faces.
6. Preserve the active area before the room discards its temporary facts. Both deferred dressing and prop choices reserve the measured swing of indoor plank leaves. Reject a miniature shell when the plan covers its visible storey in the active frame.
7. Next verify irregular plots, partial model coverage, the southeast terrain and the outstanding model-owned passage. Check the Grand Hall after the way and side stages run together. Full integration and player acceptance remain pending.

Current local evidence includes 45 plans covering 56 rooms after excluding four underground Highbluff rooms, 18 scene visits and seven offline round trips including three always-open ways. The command check caught a static painted door in the Khuzur prototype and a discrepancy between single and paired leaves. The local prototype now reads the same 2.95 by 3.5 m opening and uses two moving leaves on both sides. A cached representation can remain hidden in a different frame.

### Bree overnight work, 2026-12-20

The user asked to “Check how the interiors actually look now, fix the walls and doors and move on to the unified building plans. Keep it all on the prototype branch.”
All game edits remain local on `feat/bree-3d-miniature-city-icon-1219`. No landing, new kit family or change to the Fornost entrance.
The player will check Bree again. Keep each visual report open through that check.

1. Work from the plot assignments. `python3 -m tools.house_lab.plan_audit` checks the current Bree export against rooms and ways. It cannot certify what the renderer draws.
2. With the current map configured, run `source map.conf` then `./run.sh --headless --script tools/bree_houses_probe.gd -- --map="$MUME_MAP"`. Compare both way faces, one working hillside leaf, roof visibility on return and stepped headers at the Pony and stable. Review whole-room pictures separately.
3. Next compare actual prop extents and ground against the inner wall and threshold, including the Dainty Home beside the Open Yard. Track the southeast, ditch, West Gate and bridges separately. No global ground offset.

### Socket and wall ownership, 2026-12-20

The user wants the special-object sequence for every planned building, inside and outside. Choose the plot with the way and approach first. Sample the footprint, level the terrain, measure the foundation, then build walls, door frames and roof on one datum. In an instance the layout fixes the plot. Preserve water, neighbouring rooms and the walking surface. ADRs 0146 and 0439 apply. A basement here means masonry under the floor. It does not create an extra playable room.

The prototype consumes the side and way records, including which stretches close and the clear width and height. It replaces the old mesh transforms for accepted walls. Still retire the legacy dependency in the side producer only after proving the equivalent span, ownership, masking and discovery behaviour. Retain the old renderer for unconverted sites. Replay the original cameras and offline commands before asking for acceptance.

Run `tools/bree_houses_probe.gd` with `--all-plans` to include every accepted member. Check actual transformed bays, foundation beds, door frames, flat floors and opposite thresholds. Verify the cooked world separately. A pass at one site cannot close a different report.

### Instance terrain dependencies

[FEAT.231](../tasks/backlog/features/FEAT.231.md) supplies the local ground and water grid. The [FEAT.257 instance land epic](../tasks/backlog/features/FEAT.257.md) covers the rooms, near ground and distant backdrop. Its steps are FEAT.258 coastline, FEAT.259 ground, FEAT.260 rivers, FEAT.261 backdrop, FEAT.262 underground water and FEAT.263 dressing. Check actual landed slices before assuming an open epic has no code. FEAT.287 covers site fitting and FEAT.629 covers scanned paths and paving.

Keep the [graphics track’s city ground and water work](visuals-track.md#city-ground-and-water) as the owner of the terrain between plots. [FEAT.689](../tasks/backlog/features/FEAT.689.md) owns the contact with planned floors, foundations and approaches. Use the same sampled edge for the exposed ground and the support. Do not cover gaps with props. Repeat [FEAT.259](../tasks/backlog/features/FEAT.259.md) at Tharbad 11530 and Ost-in-Edhil 13246 and 13303. Check [FEAT.260](../tasks/backlog/features/FEAT.260.md) at 11595 and 13375 before judging water gates. Keep FIX.908 as a Tharbad bridge regression. The Pony is a house check only.

### Prototype checkpoint, 12:01 CET

The current scratch preview is `preview-mume3d-fornost-tharbad-barracks` under storage/tmp, job bree-fit-1220. The earlier preview has an obstruction at the Training Grounds. Use the newer folder with MUME_WORLD_FINE. The house plan audit finds 45 plans, 56 rooms, 65 ways, 67 exit faces and no mismatched openings. The guard tower and the frame crossing require the command tests. Screens in storage/bree-fit1 were made at c2274ff553. The subsequent 46d9300a9b moves the site survey out of the map layer for the architecture check.

The first bake exposed a 16 m error from fitting a rectangular box to the barracks group. The existing occupied-cell fit at its portal now anchors the L-shaped group. The Grand Hall used a low outdoor course across the opening. It now receives full-height support with its gate. Retain the old arrangement of ceded stretches and discovery-dependent covers until tested separately.

Open visual follow-ups include the exposed high bank in the Pony cutaway, simple courtyard frontage and backdrop, rectangular frames above rounded leaves, repeated bracing and plaster, the missing street wear at the plot boundary and sparse furniture. No user acceptance or rollout yet.

### Stabilization referrals, 2026-12-20

Keep the original tickets and acceptance tests. No blanket supersession. Track these groups together with the prototype.

| Work | Cases to check |
| --- | --- |
| Wall ownership and finish | FIX.793 single course, FIX.768 doubled house, FIX.534 earlier follow-ups, FIX.963 wall variants, MAPEDIT.1383 Log Preparation Site, MAPEDIT.1393 mixed kits. Include a dungeon control. |
| Ways | FIX.794 single drawer, FIX.934 model leaf, FIX.1193 visible exit and miniature, FIX.896 Grand Hall arch, FIX.906 stretched plots, FIX.1195 frame centring, FIX.1211 undiscovered ways, FIX.1221 frame depth. Include a cave and a hidden passage. |
| Roof | FIX.1194 scaled lids and MAPEDIT.1411 missing roof at 106590. Test full size, squeezed and cutaway. |
| Sites and ground | FIX.962 Bree hollow, FIX.1070 frame hole, FIX.1289 dark hut cells, MAPEDIT.1384 Huge Garden, MAPEDIT.1390 Village Circle, MAPEDIT.1466 Ruined Cottage. Count fallback model feet under FIX.1293 before removing rock supports. |
| Hand data | FIX.850 generated flags, FIX.1295 model placement receipts and FIX.1296 wall and door fields after FIX.1294 field table. |
| City checks | FIX.790 Fornost border, FIX.564 Tharbad docks, FIX.1206 ceded wall spans, MAPEDIT.1452 Tharbad South Gate. Preserve the Fornost entrance. |
| Held | FEAT.200 settlement miniatures including Bree hill and Rivendell valley, FIX.545 Grey Havens wall, FIX.562 tower fronts, FIX.1234 dwarven junction, FIX.1235 shared dimensions. Resume family work only after stable mechanics across Bree, Fornost and Tharbad including walls, terrain, water and gates. |

The three appearance studies are research only. Test pedestrian wear and dry ground contact before growth. Reserve every passage and leaf sweep before props. Compare roof textures, eaves, brace rhythm and night lighting. Select lining per room and face from the words and keep structural dimensions independent. The reading drafts are in the House Kit evidence folder.

### Player reports by location

Use the [per-report evidence and remaining checks](house-kit-player-review-1220.md) before assigning work. The dedicated narrow-street captures cover 9 of 17 configured street rooms. Still compare 117075, 117076, 117077, 117629, 117666, 117725, 11509 and 11552. Keep entrances and pedestrian travel clear. The matching 43 camera instructions are in storage/topics/feat-633/review-43/original.views. Replay the three first-person views from their room anchors and confirm framing against the originals. Run transition, movement and HUD checks separately.


- Bree MAPEDIT.1517–1519 cover the yard fence, duplicate window and green house joinery on Old East Road. Preserve gate and door travel, and inspect both sides of each face.
- Bree MAPEDIT.1477–1494 cover the duplicate miniature, buried houses, interior walls, street flicker, furnishings, ground, entrances, return behaviour, special homes and gate approaches.
- Fornost MAPEDIT.1495–1503 cover routes, roofs, missing half-plot walls, timber overlap, door alignment and pavement.
- Tharbad MAPEDIT.1504–1516 cover exposed interiors, roads, gate, shadows, missing frontage, mansion support, bridges, arrows and defensive wall alignment.
- Keep each original camera and acceptance outcome. A shared repair can address several reports. No report closes by association.

## Resume and references

- Run `tools/status.py brief --topic="House kit track"`. Use the current direction at the top.
   The December 18 lab handover is historical.

 - **Design and decisions:**
  - [Bree art brief](bree-art.md)
  - [the Pony](prancing-pony-art.md)
  - [the city house kit](city-house-kit.md)
  - [implementation stages](city-house-implementation.md)
  - ADRs 0382 (the Pony at Bree scale), 0384 (city house kit), 0386 (blocks before the Bree art), 0402 (a facade is a
    finish of the wall) and 0334 (one building, one roof).

## The studies

All are in the indemma-knowledge repository. Read them before designing anything for Bree, Fornost or Tharbad.

| Study | What it gives |
|---|---|
| `readings/towns-houses-2026-12-17/house-design.md` | **The design reference.** The required house design per town and class, with quotes; the word census; the kit gap list ordered by importance ("What the kit has and lacks"). It covers Bree, the Bree-land villages, Fornost, Tharbad and the Beorning settlements. |
| `readings/towns-houses-2026-12-17/prompts.md` | 10 picture prompts (not yet rendered) |
| `readings/looksmax-2026-12-18-summary.md` | **The summary of the 2026-12-18 looksmaxing studies.** The three towns side by side, what the kit must do per town, and the kit gaps' state after slice 20. |
| `readings/bree-2026-12-18/` | Bree: `streets.md`, `houses.md` (section 7: the design brief, rules marked D demanded, A allowed, F forbidden), `layout.md` (32 layout fixes and the open single-room questions), `inside.md`, `pictures/` (6) |
| `readings/fornost-2026-12-18/` | Fornost, the same four readings and 6 pictures |
| `readings/tharbad-2026-12-18/` | Tharbad, the same four readings and 6 pictures |

The December 18 studies are on knowledge main at 6cb6968. The implementation review
`readings/settlement-dependencies-2026-12-21.md` on knowledge branch
`readings/settlement-dependencies-1221` at 3c1fd4e links the routes and open checks for all three towns.

The originals of the pictures are in `keep/image-batches/looksmax-1218/` (studies) and
`keep/image-batches/house-ideas-2026-12-17/` (the concept pictures, among them `narrow-row-bree.png`, the user's
reference for Bree rows).

## Tickets

| Ticket | What | State, 2026-12-18 |
|---|---|---|
| [FEAT.633](../tasks/backlog/features/FEAT.633.md) | Bree house kit: the lab, then the Pony block, then Bree | lab slices 1-20 landed; next the Bree face |
| [FIX.1172](../tasks/backlog/fixes/FIX.1172.md), [MAPEDIT.1450](../tasks/backlog/mapedits/MAPEDIT.1450.md) | the Pony as five Bree town rooms, no shell, no miniature | in verification |
| [MAPEDIT.1453](../tasks/backlog/mapedits/MAPEDIT.1453.md) | the Bree facade layer drawn over other walls; the upper storey comes back as the kit's wall finish | open |
| [FIX.1231](../tasks/backlog/fixes/FIX.1231.md) | wall art by the lab's mural rule (172 pictures) | branch `feat/lab-mural-pictures-1217` reviewed; waits for its store push and a package with a bake |
| [FIX.1234](../tasks/backlog/fixes/FIX.1234.md) | a four-way joint gets a column | open |
| [FIX.1235](../tasks/backlog/fixes/FIX.1235.md) | wall depth and post projection in one place | open |
| [FEAT.652](../tasks/backlog/features/FEAT.652.md) | castle, tower and elven kits on the kit's mechanics | open, after FEAT.633 |

### Underground scale

House Kit owns [FEAT.104](../tasks/backlog/features/FEAT.104.md) from 2026-12-21 at the user's request. The classification report landed in d25ecaf928. Once the dwarven kit is in the game, compare the Great Hall and Small Alcove at the same camera settings. Keep walking distances, connected halls and hidden door boundaries intact.

### Houses

On 2026-12-21 the user moved the Houses topic here — “Remove houses from this track, it is its own track.”
House Kit owns close-up building fit, storey height, door scale and model selection. The former Houses tickets are complete.
FIX.797 covers the shared model chooser, FEAT.271 covers outdoor models on prepared sockets and FEAT.455 retains the fixed 4.3 m storey.
The same chooser serves settlements.

Related work includes FEAT.399 (old building pieces, Media), FEAT.634 (paving scale, Improving visuals) and FEAT.200 (settlement icons, Landmarks and special places).

### Walls and miniatures, landmarks and special places

Transferred 2026-12-21 by user request, board message 34c1c3dad85a. Check the shared building plan (ADR 0439) against each original case before retiring older fixes. FIX.1291 and FIX.1292 cover wall finishes and openings. Check non-house sides separately and keep the live miniature check. Coordinate settlement icons with Cities Icons under the existing hold. Terrain relief stays with Caves.

| Group | Scope | Tickets | Track |
|---|---|---|---|
| Walls and miniatures | **Walls and miniatures**: one owner per stretch of side (S3), the closed-side check for mouths and frames; miniatures' walls and ground | FIX.1174 (miniature wall visibility, landed 2026-12-17, live check), FIX.793 (S1-S4 and C2 landed, C2 on 2026-12-17; S5 MaterialRule.surface_of, the deletions and the check on the user's rooms remain), blocks B6/B7 folded into FIX.793; FIX.799 is done; the Pony belongs to House Kit (goal 8), FIX.963 | House Kit |
| Landmarks and special places | **Models** use the room words and authored choices. **Cities as icons** still needs Bree hill and Rivendell’s valley. | FEAT.200 (settlement icons), with terrain work shared with FIX.798. FIX.797, FEAT.393 and FIX.308 are done. MAPEDIT.903 was superseded. | House Kit |

## Order

Historical lab sequence from December 18. Follow [current direction](#current-direction) for active work.

1. **The Bree face.**
   - framing patterns per bay;
   - infill and paint per bay;
   - window sets;
   - every house a bit different (the user: "Every house should be a bit individual?");
   - fix the blank upper street fronts.
2. **Roof details.** Dormers, a cross gable, and the ridge sag on old houses.
3. **The Bree streets fixture.** Build the lab town from Bree's real rooms around the Prancing Pony: cells, exits,
   street widths from `streets.md`, house types from `houses.md`. Decide the study's open single-room questions from the
   words and record why.
4. **Pictures and the user's look.** Captures of the materials trial (`feat/lab-materials-1217`) and of the Bree
   fixture.
5. **The Pony block in the game.** Then Bree.
6. **The stone families.** Fornost: stone, flat roofs with parapets and thatch, no jetties. Tharbad: stone rows, board
   gables, walkable roofs. Then FEAT.652.

Dunland huts and hobbit smials: the kit builds only their insides, later (the user, 2026-12-18).


## Topic acceptance

- On 28 December the user prioritised the remaining elven sites after the Rivendell and High Moors handover. Preserve the pending baked valley check. MAPEDIT.530 gives Alkarambar its own marble front, FEAT.860 begins with surviving structures in Ost-in-Edhil, and FEAT.861 checks the remaining buildings against their rooms. Keep original ways, deliberate ruins and specialist architecture.

- For each new or revisited place, use the [looksmaxing procedure](../../skills/map/indemma-looksmaxing/SKILL.md) to paint the approach and study key rooms. The House Kit lead routes new illustration prompts through the TripoAI creature bodies batch session on the edit machine, using the status board. This replaces direct Codex image generation for this track. Save original images and prompts together under `readings/<place>-<date>/pictures/` in Indemma Knowledge. In `pictures.md` identify details supported by room descriptions, what could improve in play, and what the artist invented and should be left out. Check the result on the actual route (the user, 26 December 2026, FEAT.633).
- In a known instance, single room or group, show the place painting in the regional artwork slot. Click the painting or **Place** below the minimap, or type `#place`, to open the illustrated lore. Right-click a known entrance or room for the same card without moving. Match the displayed room, direction and target and clear stale menus on profile changes (FEAT.633, user and House Kit design, 27 December 2026). Check the entrance and the interior refer to the same place. Keep room artwork and regional information available. Leaving the place, opening a different card or visiting an unmapped room must never show stale art or reveal an undiscovered route.

- Inspect the final placed building across entry, cutaway, exit and return. Every occupied wall interval has one owner. The visible faces keep their own scale and materials. A retaining face cannot cover the inhabited side.
- Terrain supports the full footprint and meets thresholds in the active instance. Bridge ends meet their roads while the span stays clear. Check real slopes and intentional level changes.
- Preserve the Fornost entrance, existing routes, non-house structures and all unproved miniature sites. Keep the original representation until a whole replacement fits.

The December 20 hold below scoped the first review. The user later authorised the release fixes
merged at a6577f6e0f. The newer grade, miniature and family changes still await their own proof.
The earlier hold and lab sequence remain historical context.

- Establish a single floor datum for terrain, door, building and roof. Check placed vertices at street level on flat
  and rising plots, including adjacent rooms at different heights. The West Gate view must show the ground storey.
- Each occupied wall stretch owns one structure, both finishes and the same real openings (ADRs 0234, 0402 and 0403).
  On entry only visibility changes. The jamb, leaf, sill, foundation and ground stay put. Closed, open, secret and
  shared ways keep their interaction and clearance. Leave squeezed plots, walkable roofs and special models intact.
- Treat the interior finish separately from terrain overlap. Check material scale and filtering from the doorway
  and in cutaway, then move the camera and re-enter from cache. No doubled surfaces or flashes.
- One town representation occupies its accepted socket. Verify each approach, land contact, visibility and return
  before retiring the prior representation. A second icon on the road fails even if the new houses look correct.
- Keep the five reports below independently verifiable. Evidence comes from the affected prototype and the corrected
  build at matched cameras. A pass on main without the prototype cannot clear them.

### Bree triage order, 2026-12-20

1. MAPEDIT.1478, buried West Gate buildings. Trace the floor through export, layout and rendering first.
2. MAPEDIT.1480, moving interior walls, and MAPEDIT.1481, street flicker. Isolate geometry owners before changing texture work.
3. MAPEDIT.1479, pixelated interior finish. Compare like materials on the two faces after placement is stable.
4. MAPEDIT.1477, duplicate town. Use the existing special-place socket, with the old composition removed in the same change.

The automatic single-house fixture also needs an opening audit before release. At 5e6605efd0 the Bree export includes
28 automatic singles. Of these, 16 have their only cardinal exit to an open room on a different side from the fixed
south door, six have a south exit and six need separate investigation. Check offsets even when the direction matches.

### Prototype boundary, 2026-12-20

Historical request. See the later release boundary under [topic acceptance](#topic-acceptance).

The user in the House Kit chat asked to fix Bree in this order, “First the sinking houses, then the walls and doors.
Keep it all on the prototype branch until I have checked it again.” The user also said “I am actually almost happy
with how fornost looks from the outside, i.e with the entrance. May be do not change that”. Preserve the current
Fornost outside view and entrance. Check that shared code leaves that path unchanged. No city rollout or landing.
