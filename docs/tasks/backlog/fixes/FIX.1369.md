---
id: "FIX.1369"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "119278 without its hand row and another throne room with no named look show a throne, not a chair, on pictures after the bake"}
topic_plan: "self"
fast_check: "rule test in tests/test_props_registry.py: a throne with no named look draws no chair"
deep_check: "pictures of the rooms after the bake"
track: "House kit track"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "House kit", "fixer-1369"]
landed: "819894434b2f 2026-12-25"
landed_work: "819894434b2f"
review: {"reviewer": "claude-reviewer-1221", "model": "claude-sonnet-5-5", "day": "2026-12-24", "sha": "819894434b2f", "verdict": "land", "check": ["test_props_registry.py"], "remaining": "elven throne model for the five elven halls (stand-in m3_elven_chair); after-bake pictures", "source": "<storage>/topics/feat-633/review-43/claude-1221/review-1369-1224.md", "held_by": ["claude-reviewer-1221"], "answers": "HOLD met: the elven stand-in (m3_elven_chair) is decided by House kit lead and pinned as an exact named set in the test; iron throne texts corrected", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "landed": "819894434b2f 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1369 — An iron throne lies unused, and every throne with no named look is a chair
## Goal and scope

Request, the user's words:

- MAPEDIT.1267, 2026-11-28, 119278 Chieftain's Throneroom:
  > this is not a chrone, this is a chair!
- MAPEDIT.1267, 2026-12-17, at 119278:
  > Still, exactly the same chair. Delete this chair from the models

Outcome:

Take both chairs out of the kind and give it a real throne. Using the iron throne needs the user's word, as the file is reserved for their choice. The goblin throne stays a model request.

Area: props. Priority: asked again twice.

### Symptom

119278 drew a chair. The map-edit package of 2026-12-21 stands an obsidian throne there by hand; other throne rooms still get the chair.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: the `throne` kind in `data/props/rules.json` holds temple_wooden_chair / img_chair_plain_oak and a banner pole.
- Read: `Way_Iron_Throne_Raised_Dais.glb` has no catalogue row. `data/release/props.txt:2474` keeps it reserved for the user to bind or drop.

## Acceptance

- Made-up case: a throne with no named look draws no chair.
- 119278 without its hand row shows a throne.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture rooms: 119278

Capture lines:

```
throne:119278:side:east
throne:119278:orbit:0:0.6:20
```

## Decisions and evidence

- Map edits: MAPEDIT.1267
- FEAT.507 (list c).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-24

Branch fix/1369-iron-throne-1224 @ 1bda9f5dfa, pushed, not offered for landing (no gate, no review). Cause (read): the throne kind's default pieces in data/props/rules.json were the chair kind's models plus a banner pole. Change: the default is bmh_obsidian_throne at 2.2 (the throne placed by hand at 119278); the banner pole is dropped (it would stand inside the dais); rule test added in tests/test_props_registry.py. 119278's hand row is untouched, so it looks as before until that line is dropped. Unrun: the new test, all tests, imports, gate, bake, pictures. For the user: the iron throne (Way_Iron_Throne_Raised_Dais) stays reserved; say whether it should replace the obsidian one as the default. prop:wooden-throne and prop:goblin-chieftain-throne stay model requests.

## Note 2026-12-24

The user to the verification session, 2026-12-24, on the obsidian-or-iron throne question: "Assign to house kit as well". House kit decides the default. Work so far: fix/1369-iron-throne-1224 @ 1bda9f5dfa (obsidian default at 2.2, banner pole dropped, unrun); the iron throne stays reserved until decided.

## Note 2026-12-24

thrones per culture on fix/thrones-1369-1224; no gate or bake on this machine; census in review-43/claude-1221/thrones-1369.md

## Iron and pale marble thrones installed (user: Use it)

The user, 2026-12-24, on the iron throne he had kept back for the halls 7928, 102838 and 9321: "Use it". Installed in the checkout (assets gitignored, NOT yet in the store): the mended iron throne in place of Way_Iron_Throne_Raised_Dais (seat hole filled, 2873 triangles, piece way_iron_throne, Low copy, stand-in hash, provenance) and the pale marble throne Dwarven_Marble_Throne (piece bmh_marble_throne, Low copy, stand-in, provenance, release lists). Hand rows: iron in mume:507391 (7928, east wall), mume:13203107 (102838, east dais, north of the hidden way), mume:9940890 (9321, north-east corner); pale marble in mm:119367 (west end of the table) and mume:13169807 (120948, centre, upright: the toppled pose is not drawn). The iron model stays bound to no default kind (test). Open: the store push was refused (the store holds a newer props pack from fix/tharbad-walls-1632-1224; push needs --take-mine or that branch landed first), so data/store.json is unchanged and the rented smokes were not run. The bake must show: 7928, 102838, 9321 with the rust-dark iron throne against the wall and a flat seat, 119367 and 120948 with a pale grey-white marble throne, no throne standing in a way or a door, the rest of the throne rooms unchanged (obsidian, troll seat, elven chair, ebony seat).

## House kit, 2026-12-24: waits for the props pack

fix/thrones-1369-1224 @ 606ffecc2a. The store's props pack holds pieces of fix/tharbad-walls-1632-1224 (FIX.1632), which is not on main; pushing over it would drop them. After that branch lands: merge main, push the props and texture_variants packs the normal way, one rented run, review, next bake. The two models lie only in the worktree mume3d-thrones (assets are not in git) and as sources in the topic folder.

## Independent review 2026-12-24 · 3be0276a39d0 · claude-reviewer-1221

- reviewer: claude-reviewer-1221
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: 3be0276a39d0
- verdict: hold
- check: test_props_registry.py
- remaining: elven/silvan throne is the chair kind's own m3_elven_chair and the test exempts it (SHARED_SEATS); after-bake pictures missing
- source: <storage>/topics/feat-633/review-43/claude-1221/review-1369-1224.md
- holders: claude-reviewer-1221
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Acceptance and open remainder (House kit lead, 2026-12-24)

Acceptance: a throne fitting its people; elves: the high elven seat (m3_elven_chair at 1.4 m) stands in as the throne for elven and silvan halls (120181, 13355, 13403, 17894, 22021); the orcish and trollish seat night_troll_seat is shared with the chair kind on purpose. OPEN REMAINDER: a real elven throne model is still to be made (docs/model-requests.md). The test names both shared seats with their rooms and fails if a third model or another kind shares one. The iron throne has no dais of its own; the halls' words name one.

## Independent review 2026-12-24 · 819894434b2f · claude-reviewer-1221

- reviewer: claude-reviewer-1221
- model: claude-sonnet-5-5
- day: 2026-12-24
- sha: 819894434b2f
- verdict: land
- check: test_props_registry.py
- remaining: elven throne model for the five elven halls (stand-in m3_elven_chair); after-bake pictures
- source: <storage>/topics/feat-633/review-43/claude-1221/review-1369-1224.md
- held_by: claude-reviewer-1221
- answers: HOLD met: the elven stand-in (m3_elven_chair) is decided by House kit lead and pinned as an exact named set in the test; iron throne texts corrected
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
