---
status: proposal
made: 2026-11-28
by: Orga reshape session, for the coordinator to put to the user
---
# Asset management: review and proposal (report only)

The user (2026-11-28, via the coordinator): "add mentions of this, the models catalog, the required models catalogs etc. Raise
the question of managing assets in general and make them review it." This page answers the second half. Nothing here is
moved or deleted; every change below waits for the user's OK, and `keep/` is never deleted.

Counts are from read-only scripts on main, 2026-11-28. The catalogue index itself (where each list lives) is in
[assets and models](../../current/assets-and-models.md#catalogues).

## What a player sees go wrong

- **A model is made and paid for, then never shows.** The Tower Hills way station (MAPEDIT.229) is the clearest case. Its
  L-shaped wagon model was installed on 11-22, but the room still shows the default hut. No hand row names the model. The
  only way that could place it (a special-object socket) was refused by a fit rule (the doors would need scale 1.26, and the
  band allows 1.2), and the refusal was written down only as prose in `model-requests.md`. Nothing failed, so the ticket went
  to the user as done. The palisaded woodmen village is the same case.
- **About 350 of 895 installed pieces are drawn nowhere** (by literal name; `tools/model_census.py` is the better count, but it
  needs a 25-minute run and no gate runs it). 97 are named by nothing at all, for example the free rock entrances
  `entrance_rock_free` and the great mossy oak `grove_oak_great_mossy_2k`.
- **The wish list is not true.** `docs/model-requests.md` has 502 rows for 481 things (21 twice). 182 rows still say
  "requested", and 12 of those are already installed (the Mannish ruin wall run, breach and corner, the collapsed barn...).
  42 of its 46 links to picture prompts are dead (the prompts moved to indemma-knowledge).
- **The usage list is three weeks old**: `docs/model-usage.md` counts 685 pieces; there are 895.
- **The things database check crashes** (`tools/things.py check`, `tools/thingsdb/core.py:177`: 15 records have a string
  `subject`, the way station and the woodmen village among them), so nothing guards the 2,867 thing records; its unit test is green.

## The questions and one source of truth for each

| Question | Today (spellings) | Proposed single source | Kept true by |
|---|---|---|---|
| Which model stands in which room | 4: `layout_hand.json` `model` (res:// path, 177 rooms), `gems_hand.json` (thing id + piece, 18), house pads `house_waves.json` (340) and rule picks in code (`HOUSE_PICKS`, `mouth_choice`, `rules.json`); plus docs that say "placed" | **one hand row per room** that every picker yields to (room, piece key, corner, turn, scale), as the Fable note on MAPEDIT.229 already proposes; the other layers stay rule *defaults*, never a second answer for a room a hand row names | a bake check: every hand row's piece is what the baked world draws in that room, or the bake fails naming the rule that refused it |
| Which models exist | `imported_pieces.json` (895, key -> glb), kit files, things records, about 50 glbs under `assets/props` that no catalogue lists, and 12 hand-named glbs that are no piece (Blue Mountains Hold, the watermill, the Skull Gate) | `data/props/imported_pieces.json` (the piece key is the id everywhere) | install.py writes it; a test: every glb under `assets/props` is a piece or listed as retired |
| Which models are wanted, and their state | `model-requests.md` (free-text status), things record `status`, census status: 3 vocabularies | the **things record** (`data/things/`), one status vocabulary; `model-requests.md` becomes a generated view of it | `things.py check` fixed and in the gate; the view regenerated, not hand-edited |
| Which model is used where (counts) | `model-usage.md` by hand after releases | `tools/model_census.py` output, written by the release package | the package writes it; no hand copy |
| Raw Meshy job -> piece | only via kit `source_file` or a things record `jobs` path (196 of 781 job folders) | the things record's `jobs[].job` + `models[].installed` | a census line: keep/meshy folders named by no record (report, never delete) |
| Kinds of special rooms and their models | `docs/current/room-kinds.md` (hand) | stays the reading guide; its model column links piece keys, its counts come from `tools/room_kinds_census.py` | the census, run with the model census |
| Looks and families for prompts | `tools/meshy/family.json` | unchanged (one source already) | `tools/meshy/test_prompt.py`, moved into `tests/` |
| Pictures | `data/images/library.json` | unchanged (one source already) | existing tests |

## Names

One model has up to four names today, for example `building:gamma-house-way-station` (thing), `places-1/way-station.glb` (raw
job), `icons_way_station_gamma` (piece key) and `Way_Station_Gamma.glb` (file). Kits differ from their pieces' prefixes
(`alchemists-works` -> `alchemy_*`, `demon-dungeon-wall` -> `dungeon_*`). Proposal: the **piece key** is the name every hand
row, rule and room-kinds row uses; the thing record is the one place that links thing id, job and piece key. Existing names
stay (no renames); the check is that every name a hand row or rule uses resolves to a piece.

## Checks to add (each fails, none prints only)

1. **Named model drawn** (bake): a hand row's piece is in the baked room, else the bake names the refusing rule. This one
   closes the MAPEDIT.229 class.
2. **Installed with an open ticket is placed** (gate): a things record `installed` with an open ticket has a hand row or a
   rule naming its piece, or a written `none` with a reason.
3. **Every name resolves** (gate): every piece key or res:// path in hand layers, `rules.json` and room-kinds resolves to a
   piece in `imported_pieces.json`.
4. **things.py check passes** (gate), over the real records (15 to fix).
5. **Requests agree with things** (gate, while `model-requests.md` is still hand-kept): no row "requested" whose thing is
   installed; no repeated id.
6. **Orphan census** (report, with the release package): pieces drawn nowhere, glbs in no catalogue, keep/meshy folders named
   by no record. Report only; the user decides each.

## What could be deleted (only with the user's OK, one list at a time)

- Duplicate rows in `model-requests.md` (21) and its dead prompt links (42): fix to the knowledge repo's paths.
- `docs/model-usage.md` as a hand file, once the census writes it.
- Pieces drawn nowhere and named nowhere (97): a list for the user, "use, place or retire" each. Retiring removes a piece
  from the catalogue and the store pack, never its raw source in `keep/meshy`.
- Nothing in `keep/` (user rule).

## Order, if the user agrees

1. Fix `things.py check` and put it in the gate (small, tools-only).
2. The MAPEDIT.229 class: authoritative hand row + check 1 (the one fix the player sees; a bake change, its own ticket).
3. Checks 2, 3 and 5 (tools-only).
4. `model-requests.md` and `model-usage.md` as generated views; the orphan census in the release package.

## After the second opinion (Fable, below): what changes

Fable agrees with the diagnosis and the direction, and is stricter in three places. This page takes its points:
- **One hand spelling, not two.** The 177 `model` path keys and the 18 gem rows become one hand row keyed by piece key; the
  path spelling is then forbidden by a test (principle 1).
- **A hand row is drawn as told.** Fit rules shape the land around it; only "no ground" or "in water" stops it, caught in the
  gate's dry check, not at the bake. (Decision 1 for the user.)
- **Check 2 becomes "every installed piece's `target` resolves"** to a real rule, pick list or hand row, or `none` with a reason
  and a date (all 855 kit items carry a `target` today, and nothing resolves it). A ticket's state is not used: a sweep closed
  MAPEDIT.229's.
- **Check 5 is dropped** (it guards a file this plan replaces); the 21 duplicate rows are removed once.
- **Check 6 goes into the landing summary** (the change since the last release), not into another hand-kept list.
- **Also fix** `tools/house_waves.py:476`, which reads the look word "model" ("drawn as a 3D building") as "a model was chosen"
  and skips the place; without it the house pass skips such places whatever the hand row says.
- **Missing pieces now listed:** cost per model (credits in the things record's job, so "paid for, drawn nowhere" is a number;
  the short list of costly single buildings and places goes to the user, the cheap kit leftovers do not), a second copy of
  `keep/meshy` (11 GB of paid sources on one machine), ownership by ticket not by session, and an ADR in the landing that
  changes `model-process.md` and AGENTS.md.
- **Not to do:** retire the 97 "named nowhere" pieces before a model census (folder and prefix picks hide from a name count);
  commit a generated 238 KB `model-requests.md` (print it instead); gate on the room-kinds census or a count of undrawn pieces.

Revised order (Fable's; steps 3-5 are a new topic against the 11-25 "no new topics" rule and wait for the user):
1. Check 3 (every name resolves), the things check over real records, the `house_waves.py:476` fix. Tools-only, no bake.
2. The one unrefusable hand row and check 1, proven on the way station and the woodmen village. One bake, with the houses
   and special-objects work.
3. `target` resolves; no ticket reaches the user without a commit to its spec since its last "broken".
4. Things records take over the wish list (purpose, ticket, importance, owner fields first); the two hand lists stop; cost field.
5. The census change in the landing summary; the costly-unused list to the user.

**Step 1 done (2026-11-28, branch tools/asset-checks, tools only, no bake).** `tools/things.py check` no longer crashes on the 15 records whose
`subject` is a sentence (the schema is `{db, key}`); it reports them, and a test runs the real check over the real records. The 15 are not
rewritten (the sentence is a description, no unambiguous `{db, key}`), so the check still has findings. `tools/house_waves.py` no longer skips
a place that is only drawn as a stood building: it skips one only when a hand line names a model (the output `house_waves.json` is written by hand
runs, not the bake, so nothing changes in the bake until it is regenerated and committed). `tools/asset_names.py` is the report-only check 3
(exit 0 always; whether its counts become ceilings is the user's call).

## Decisions for the user (in game terms)

1. When you name a model for a room by hand (this house, this corner, this size), should it always be drawn as told, with the
   land shaped to fit it, even where today's fit rules would refuse it (doors a little too tall, yard not full)?
2. Should a model that is installed but stands in no room stop a landing unless someone wrote down why?
3. May the hand-kept wish list of models and the hand-kept "built, not used" list go, replaced by lists the tools print from
   the per-model records? (`docs/model-usage.md` is three weeks stale today.)
4. Do you want the credits spent recorded per model, so you can see which paid buildings and places are still not in the game?
5. Should the raw paid model sources (11 GB, on one machine only) get a second copy somewhere?

### The user's answers (2026-11-28)
1 and 2: answered earlier (ADR 0151, ADR 0152).
3. The hand-kept "built, not used" list (`docs/model-usage.md`) goes: "we should have an asset list somewhere else, automated,
   anyways". It becomes a list the landing generates after each release bake (every installed model, what places it, rooms
   drawn); the landing summary prints the change. The request list (`docs/model-requests.md`) stays, the one wish list, and
   "must be part of" the model skills: skill indemma-request-model adds a row, each model skill moves its row at its step.
4. No credits recorded per model ("No").
5. No second copy by the tools: the user backs up `keep/meshy` by hand.

## Review (Fable, 2026-11-28)

Verdict: the diagnosis is right and the direction is right. The proposal is too soft in three places (it keeps two hand
mechanisms, lets a hand row still be refused, and adds checks on a file it plans to generate), and it misses money and backup.

Spot checks on main today hold: 895 pieces; `icons_way_station_gamma` named only in the catalogue, provenance and its
things record; 18 gems; 2,867 things records; 21 repeated request ids; the `things.py check` crash. Two corrections:
- **The crash is not one record.** 15 records have a string `subject`, among them the way station, the palisaded woodmen
  village, the Troll Caves and Trail-in-the-camp gems. `tests/test_things.py` is green while the real check cannot run.
- **Recount the uncatalogued glbs.** I count 945 under `assets/props` against 895 pieces: 50, not 94.
- New fact: all 855 kit items already carry the `target` that `install.py` demands. So "every model names its use" is
  already enforced, and is a prose promise nothing resolves. The way station proves it.

### (a) One source per question
- **Which model in which room: agree, but finish it.** The proposal says "one hand row per room" and leaves both hand
  spellings alive (`model` = res:// path on 177 spaces, and the 18 gem rows). Principle 1 asks for one, with the old one
  deleted. Name the file, use the piece key, migrate the 177 `model` keys, then forbid the path spelling by a test.
- **A hand row must not be refusable.** The proposal's check says "or the bake fails naming the rule that refused it".
  That keeps the fault and moves it to the most expensive moment. A hand row's corner, turn and scale are taken as told;
  fit rules shape the land. Only "no ground" or "in water" may stop it, and the dry check catches those in the gate.
- **Model id list = `imported_pieces.json`: agree, with a gap.** 12 of the 70 hand-named glbs are not pieces (Blue
  Mountains Hold, the watermill, the Skull Gate): register them, or the "name resolves" check needs a second list.
- **Wish list = things record: agree, with conditions.** 293 of 502 request ids have no things record, and things has no
  field for purpose, ticket, importance or owner. Add those first. "Placed" must be computed from the hand row or the
  census, never typed: today's `derived_status` already does this for the other states.
- **Do not commit the generated `model-requests.md`** (238 KB, a conflict on every branch): print it, or write it at landing.
- **Usage counts: agree.** Split the census: the half that needs no Godot run (named by a rule, hand row or baked row)
  can run in the gate; the 25-minute drawn-rooms count stays with the package.

### (b) The checks
- **Check 1 (named model is drawn) is the highest value.** It is a rule, not map state, as long as it reads the hand rows
  and never a recorded room list. Run it through one function in the bake stage and in the release verify.
- **Check 3 (every name resolves) is the cheapest and should be first.** Pure rule, tools-only, no bake.
- **Check 2 leans on ticket state: replace it.** "Installed with an open ticket" breaks when a ticket is closed by a
  sweep, which is exactly what happened to MAPEDIT.229. Better: every installed piece's `target` resolves to a real rule,
  pick list or hand row, or is `none` with a reason and a date. This also enforces the 14-day rule that
  `model-process.md` states and nobody runs.
- **Check 4: yes**, run over the real records (15 to fix). **Check 5: do not build it**; it guards a hand file the
  same proposal replaces. Remove the 21 duplicates once.
- **Check 6: an unowned report is `model-usage.md` again.** Print the change since the last release in the landing summary.

### (c) Missing
- **The second bug in the way station case.** `tools/house_waves.py:476` reads the look word "model" as "a model was
  chosen" and skips the place. The word means "drawn as a 3D building". Rename the look value or test for a real model
  name. Without this the house pass keeps skipping such places whatever the hand row says.
- **Silent stand-ins and refusals.** A place that asks for a model and gets the default hut (195 of 207 house fronts)
  should be listed; a fit refusal of a rule-picked model should leave a row (rule, numbers), not a sentence.
- **Acceptance sweeps.** A ticket with no commit to its spec since its last "broken" must not reach the user's page
  (in the earlier Fable note; the proposal dropped it).
- **Money.** No record holds what a model cost; "165 credits" is a sentence in a kit file. Add the credits to the things
  record's job, then "paid for, drawn nowhere" is a number. Split the 349 undrawn pieces: kit leftovers (arcane
  workshop 44, rustic 34, dungeon 21) were cheap sheet cuts; single buildings and special places are the costly ones
  and are a short list. That short list is the one worth the user's time.
- **Backup.** `keep/meshy`: 11 GB of paid, unremakeable sources on one machine; `store.sh check` is not OK today.
- **Ownership.** `model-process.md` names an "integrating session" per model; sessions die (11-18). Own by ticket.
- **Reuse first.** Nothing searches the made pieces by what they are; the `what` field is there for it.
- **Docs and ADR.** `model-process.md` and AGENTS.md say a wish is a hand row in `model-requests.md`: same landing, ADR.

### (d) Not to do, to delete, order
- Do not retire the 97 "named nowhere" pieces yet: picks by folder or prefix (`grove_*`) hide from a name count. Census first.
- Do not gate on the room-kinds census, and do not add a count ceiling for undrawn pieces: both would assert map state.
- Delete `docs/model-usage.md` now. Three weeks stale is worse than absent.
- No renames: agree. New pieces only: the piece key is derived from the thing's name.
- Order I would use:
  1. Check 3, the things check over real records (15 fixes), the `house_waves.py:476` fix. Tools-only, no bake.
  2. The one hand row, unrefusable, plus check 1; the way station and the woodmen village are the proof rooms. One bake.
  3. `target` resolves (replaces check 2); the sweep rule.
  4. Things takes over the wish list; `model-requests.md` and `model-usage.md` stop being hand files; cost field.
  5. Census change in the landing summary; the costly-unused list to the user.
- "No new topics" (11-25): step 1 rides along, step 2 belongs to the open houses and special objects work, 3 to 5 wait.

### Decisions for the user
1. When you name a model for a room by hand (this house, this corner, this size), should it always be drawn as told,
   with the land shaped to fit it, even where today's fit rules would refuse it (doors a little too tall, yard not full)?
2. Should a model that is installed but stands in no room stop a landing unless someone wrote down why, instead of
   being a note in a list?
3. May the hand-kept wish list of models and the hand-kept "built, not used" list go, replaced by lists the tools
   print from the per-model records?
4. Do you want the credits spent recorded per model, so you can see which paid buildings and places are still not in
   the game (a short list to place, redo or drop)?
5. Should the raw paid model sources (11 GB, on one machine only) get a second copy somewhere?
