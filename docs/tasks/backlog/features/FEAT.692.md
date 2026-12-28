---
id: "FEAT.692"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Each migrated house uses a single complete renderer. Retire old house dispatch only at zero uncovered house spans, retaining unrelated cave, fortification and bespoke uses."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare the old house inventory with plan ownership, detecting missing, duplicated and unsupported plots."
deep_check: "After approval verify each family across distance, entry, reload and cutaway. Check non-house consumers and prevent legacy house calls recurring."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House Kit", "House kit"]
landed: "78530520b28f 2026-12-26"
landed_work: "3c92bd6f557f"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.692 — Retire legacy house walls by verified building coverage
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Retire legacy house walls by verified building coverage. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FEAT.690, FEAT.691 and user review. Cases include MAPEDIT.1453 and FIX.793.
Capture rooms: 117690, 117078, 117710

Fact and owner: side.stretch_owner in bake/side_pieces/side_stretches.py.

## Acceptance

- Each migrated house uses a single complete renderer. Retire old house dispatch only at zero uncovered house spans, retaining unrelated cave, fortification and bespoke uses.
- A kit house in a street view at 60 m and at 120 m draws clearly fewer triangles than close by and looks the same: its poured walls, roofs, towers and parts carry their own middle and far levels.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Compare the old house inventory with plan ownership, detecting missing, duplicated and unsupported plots.

Deep check — After approval verify each family across distance, entry, reload and cutaway. Check non-house consumers and prevent legacy house calls recurring.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

## Handoff / resume

2026-12-20 CET. Local prototype only. Start with the focused check above. Keep open through independent review and user recheck.

## Study and coverage checkpoint, 2026-12-21

Read-only survey using tools/house_census.py on the available pre-release world. 317 open-world sites, 67 flagged, 37 of those tagged house, hut or farm, 26 single-room. These are geometry leads, not verified defects. First compare 118155 west to 117865, 118164 south to 118163, 110305 south to 110170 and unflagged control 118154 east to 118073. All four draw models in the survey. Check actual ownership and measure before changing a renderer. Preserve the supported exterior, cultural and bespoke cases. Keep legacy non-house users. Survey files storage/topics/feat-633/house-inventory-0254.json and .txt on Arch.

## Note 2026-12-21

Prototype a847050450 measures final drawn terrain including cuts at a fitted model envelope, independently of wall-kit flags. Existing data survey storage/topics/feat-633/model-support-0352.json. West Tool Shed 118155 low -1.107 high +0.278. South Cosy Cabin 118164 -0.637 to +0.453. South Small Cottage 110305 front centre level, high +1.26 elsewhere. East Cow Shed control 118154 within 0.056. Verify actual mesh base, threshold and transitions before changing support. The final plane solve replaces initial terrace rims. Hold d7e0ce9f63ba.

## Note 2026-12-21

Outside study using the 05:41 released data under ../mume3d/data/world. 316 open-world sites, 190 instances and 126 in-room or whole-cell. The latter show 94 named models, 1 wall-kit group, 1 gem and 31 other or unclassified. Only 84 had a measured single-model envelope. Of these 12 dip more than 0.25 below floor and 20 rise above by that much, potentially overlapping sets. The catalogue accepts 61 of 161 edge-house records before ground and placement guards across the map. Do not equate this with migrated sites or with evidence of a walk fault. Files storage/topics/feat-633/outside-0920.{json,log}. Check the roof plan against the selected edge model and orientation before widening scope.

## Note 2026-12-21

Correction to the preceding subtotal from the JSON grouping. 189 instances and 127 in-room or whole-cell sites (94 named models + 1 wall-kit + 1 gem + 31 other). Total 316 unchanged.

## Note 2026-12-21

21 Dec Tharbad roofs. User saw old roofs. b8003c82d8 removed the whole city from HouseKitCrown to preserve the inn and walkable roofs. Read-only run on bf67bc4ef6 yields 9 candidate buildings in 10 rooms. Keep split inn rooms 11532/11533, upstairs routes and any overlapping room such as 11587 above 11493 clear. Verify entrances and walking before replacing these roofs. Evidence storage/topics/feat-633/review-43/tharbad-roof-audit.md.

## Note 2026-12-21

Correction after reading the Thirsty Ranger’s Inn and tower routes. 11587 is falling through air, no floor. 11586 is one cell southwest of 11491. Keep four-roof loop, test west shoulder and cap above actual tower, preserve all drop destinations and hatch. See storage/topics/feat-633/review-43/inn-roofs.md.

## Note 2026-12-21

Tharbad roof prototype d8bbf9b70f on proto/tharbad-roofs-1221 only. User requested keeping four western roofs and falls. Moved eastern roof over Illusionist house and cap over tower, followed by three air rooms. Added a narrow crossing and a ladder. Map fixture passed. Await slot for offline and picture checks. No request to land.

## Houses everywhere, 2026-12-22 (House kit)

Design note storage topics/feat-633/review-43/claude-1221/everywhere.md, pilot feat/house-everywhere-1222 @ 2460ef1e34 (type rule, nothing converted). 899 old roofs: 303 of other peoples; of 596 only 130 are whole houses seen from outside (112 new), 17 town plans, 237 seen only from inside, 75 inner rooms, 112 no house, 25 undecided. DECIDED by the House kit lead from the user's words ('Walls jumping around together with terrain was one of the main issues', 'The building should sit in a socket like a gem') and the track's acceptance: houses in villages stand on their PLOT (walls are the room's walls), fitted houses only on the land and in squeezed rooms. OPEN for the user: may inner rooms (bedroom, kitchen) join the house they open into under one roof (reverses ADR 0501). First package: Homestead Road, Overgrown Cart Path, Greenholm, after feat/bree-street-1222.

## Census of everything built outside the towns, 2026-12-24

576 places outside the cities; 4358 of their room sides still stand on the old wall kit (whole world 20490; Moria and the Blue Mountains halls 3296, cities in work 3386, caves and mines 9450). 16 batches, 459 places, and a return-later list (old Numenorean forts, Dunland, hobbit holes, orc towers, mills, temples, tents, tree homes): storage/topics/feat-633/review-43/claude-1221/outside-census-1224.md, .json, .py. The user's go for all of them is in FEAT.633. First samples: four stone forts and towers (feat/outside-forts-1224), three timber homes (feat/outer-homes-1224).

## Dependency taken from this record's own text, and user review (2026-12-25)

Depends on: FEAT.690, FEAT.691

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
