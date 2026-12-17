---
id: "FIX.797"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9ea818bbe17c 2026-12-15"
asked_user: "2026-12-16 9ea818bbe17c 7a808098f9866727 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/chooser-types"
---

# FIX.797 — One model record per place: what a hand or the words say is drawn; nothing dropped or swapped silently (root cause 2026-12-02)
kind: fix
priority: P1 (proposed; the user asked for Fable on eight items of this class: MAPEDIT.1114, 1129, 1130, 1315, 229, REQ-49, REQ-51, REQ-58)
area: models/placement (bake, hand layers, props, client)
absorbs: FEAT.393 (the approved 11-28 design, never started), ADR 0210 steps 2-5 for props; builds on FIX.785 and FIX.774 (landing)
evidence and running notes: `<storage>/rootcause-2026-12-02/findings/models.md`

## Problem

The model or prop a player sees in a room is decided by pickers that do not read what the ticket, the hand record or the room's
words say, and when a hand does name a model, later stages may shrink, move or drop it without a record. Seven causes, all read
from main's code and world pack (no bake or Godot run):

1. **A way-in's house is a hash pick from a pool of unlike models, under one height cap.**
   `src/shared/rooms/door_look.gd:874 entrance_model()` turns any `icon == "house"` outside six regions into the look `cottage`.
   `bake/entrance_fronts.py:83 pick_piece()` takes `pool[hash(space number) % len(pool)]`; the pool for `cottage` is six models
   from a low cottage to `entrance_gabled_timber_house` (1.05 x 0.84 x 2.0, a tower house) and a bare roofed doorway.
   `fit_of()` (:132) scales by `min(box_w/w, box_d/d, tallest/h)` with `tallest` 8.0 for every cottage piece. The Bee-keeper's
   Abode (one room) so gets `buildings["9575:south"]` 4.19 x 3.36 and 8.0 high: REQ-51's "5 storey building". 136 ways are picked
   this way; 11 carry the tower house, 9 the doorway.
2. **A hand space's `family` never reaches its icon.** `tools/found_gd/layout/layout_placement.gd:609-619`: `icon = "house"` unless room
   counts say tower, cave or gate; only a hand `icon` key overrides. `family: "village"` (Hidden Village, Farmyard; of 23 hand
   villages 5 have no icon and fall to `house`, 6 more carry a hand `house` or `hut` icon) is read by no drawing code, so a village is a cottage (MAPEDIT.1116, REQ-23).
3. **Six hand spellings of "this model here", five pickers, and a front's hand keys cannot say where.** layout_hand.json
   `spaces[].model` (181), `portals[].model` (6), `rooms[].house_model` (258, written by a rule), `rooms[].way_models` (14),
   `spaces[].stairwell_model` (17), gems_hand.json (25 rows). `bake/building_fronts.py:153 HAND_KEYS = ("along", "width",
   "depth")`: no corner, turn, scale, storeys or piece. Of the 289 building rows, 145 draw a hand model squeezed into the kind's
   box, 79 the hash pick, 25 a culture table (TOWER_PICKS / HOUSE_PICKS / GATE_PICKS), and 40 nothing: the icon's own built shape,
   the "default hut" (MAPEDIT.229's 113719:north, MAPEDIT.1301's 12861:south, REQ-31's 107213:north), with no record that it is
   a fallback.
4. **Props are drawn by kind; the facts the bake wrote are not read.** `data/props/rules.json:2183`: the default `throne` is the
   piece `chair` (MAPEDIT.1267; the reading says "huge, bronze throne covered in dented armour and bloody skulls"). `:1528`:
   `hearth` always carries `{procedural: hearth_fire}`; props.json.gz has `hearth@north, state: broken` for 9188 and the fire burns
   (MAPEDIT.1302). `bones, amount: littered` in 115709 is asked and not drawn, with no record (MAPEDIT.1000; the props review's
   F3/F4). Signs are the procedural `fingerpost` / `trade_sign` (`:2451`, `:5272`) while `ks2_sign_board_wall`,
   `ks2_sign_hanging_bracket` and three `rustic_signpost*` pieces are installed and named by no rule (MAPEDIT.1130).
5. **A seat rule drops a hand model, and a rule change undoes a hand placement.** `building_fronts.lay()`: no seat meant
   `no_ground` and no model. ADR 0163 (11-28) removed the inside seat for every front and un-seated the elven boathouse
   (REQ-49, MAPEDIT.1122). 13 hand-modelled fronts are not laid on main; FIX.785 handles the four `no_ground` ones.
6. **Facts the user gave sit in `evidence` prose.** "north-west corner, wings along W and N" (229), "of numenor origin" (5047),
   "smaller, closer to the south border" (12861): no field, so no code can obey or check them.
7. **Models and props made for a place are installed and then named by no record** (`icons_way_station_gamma`, the sign boards):
   docs say "installed, not placed" and nothing fails.

## Why it was possible

- No single owner of "which model stands here". Each stage added its own picker and its own hand spelling (four on 11-28, six
  today), and precedence is whatever order the stages run in.
- Pickers are keyed by a coarse word (icon `house`, kind `throne`) and break ties by hash. The catalogue rows of the pieces carry
  no storeys, footprint class, material or state, so a matcher has nothing to match on; "any of the pool" was the only possible rule.
- The fallback is a drawing, not a fault: PortalIcon's own shape, the kind's default spec, a dropped prop. No row says "this is a
  fallback", so no census could count it and no gate could fail on it.
- Fit rules outrank the hand: a seat or socket rule may refuse a hand model (R10, FILL_MIN, `no_ground`) and the old drawing
  stays. A rule change (ADR 0163) is not checked against the hand rows it un-seats.
- The hand spec format has free-text `evidence` but few fields; workers wrote the user's placement words there in good faith.

## Why it was hard to fix

- **Most of these were never tried.** 14 of the 17 MAPEDIT records here read "Outcome ... pending" with no commit but the id
  reservation; the 12-01 sweep staged them as landed (a date in a hand-spec file name matched the ticket number; a `## Class`
  link, "fixed with it", was read as a fix). The user checked rooms nobody had touched.
- **Where it was tried, the only tool was the wrong one.** MAPEDIT.229: the L house was generated three times and installed on
  11-22; the one path that can say corner, turn and scale (a gems row) refused it on generic fit rules (scale 1.26 over a 1.2
  band, 77% fill under 85%), the worker wrote "installed, not placed" in a doc, and the room kept the default hut. Failed 11-15,
  11-28 and 12-01 with no commit between.
- **The root-cause design exists and was approved, but was filed as a feature.** FEAT.393 (2026-11-28) holds the one-record
  design with the user's answers (ADR 0151: "Hand-named models are always drawn as told ... with the land shaped to fit"; "If we
  created a special model, it should be used, at least in the place we made it for"). Handoff: "Implemented: nothing (plan)". No
  commit names it. Stabilization rounds take fixes; the feature waited while per-room edits kept going through the old pickers.
- **Per-room fixes cannot hold.** A hand `model` fixes which file is drawn, not its box, side or height; an `icon` override fixes
  one place and leaves the default; the next rule change (the seat rule, the look's pool gaining a piece, which reshuffles every
  hash) moves it again.
- **Verification looked at the wrong thing.** Checks asked "is a model drawn at this way" (yes: the hash pick or the default
  shape), never "is it the model the record names, at the told place, of the told size".

## Solution

One ticket, seven steps. Steps 1-4 change no picture (data and readers, proven by equivalence); steps 5-6 change pictures and
ride one package bake; step 7 is the check that keeps it closed. Each step is a branch with its own test.

1. **One record: `data/overlays/models_hand.json`** (FEAT.393 section 1, as approved). One row per place: `id`; `where` (`room`,
   `way` "room dir", or `space`); `piece` (a key of imported_pieces.json) or `thing` (`building:x`) or `"built"`; and the place as
   fields, each taken as told: `corner` or `at`, `turn`, `scale` or `fit` (e.g. "a third of the cell along N and W"), `stands`
   (on / inside / over / on_water), plus `culture`, `state`, `storeys`. A gem is the same row with a `socket` block. Read only
   through `bake/hand_layers.py models()`. `tools/models_hand_migrate.py` moves the 181 + 6 `model`, 14 `way_models`, 17
   `stairwell_model` and 25 gem rows (`fit: "front"` keeps today's box); the 258 rule-written `house_model` lines leave the hand
   layer and become the houses rule's picks in the bake (the user, 11-28: "Yes, please"). Test: old and new spellings resolve
   every place to the same glb.
2. **Readers switch, old paths deleted.** `src/shared/rooms/edge_ways.gd:929` (portal `model`), `EdgeTable.building_models()`,
   `bake/building_fronts.py fronts_of()` (HAND_KEYS gains corner, turn, scale, piece, storeys; the row reaches `lay()`),
   `bake/house_pads.py`, `tools/house_waves.py`, `src/runtime/rooms/entrance_models.gd`, `map_roof.gd named_house_model()`,
   `bake/socket_bed.py` through a `gems()` view. Forbidding test at 0: no `model`, `house_model`, `way_models`,
   `stairwell_model`, `model_scale` key in layout_hand.json, the specs or world_overlay.json; no gems_hand.json; no res:// path
   in a row.
3. **One chooser for every place without a hand row: `bake/model_choice.py choose(place_facts, catalogue)`.** It replaces
   `door_look.entrance_model()`'s cottage fall-through, `entrance_fronts.pick_piece()`, TOWER_PICKS, HOUSE_PICKS, GATE_PICKS and
   the house-waves pick.
   - Catalogue: every piece that may stand as a building gets `storeys`, `footprint` (hut / house / long / hall / tower / gate /
     doorway), `culture`, `material`, `state` in imported_pieces.json (tagged once by reading their contact
     sheets; `tools/assets.py install` refuses a building piece without them).
   - Place facts, hand over reading over rule: kind (step 4), storeys (the place's own levels; 1 for a one-level place), room
     count, culture (place_culture.json), state (desolation), and size words from the name and description (small, hut, cottage,
     hall, long, woodhall, tower) through data/vocab word lists.
   - Rule: filter the pool by facts, then the stable tie-break among what is left. Height = storeys x storey height (one constant
     with the tower rule), never `entrance.tallest` alone. A one-room, one-level place cannot take a piece of more than one
     storey; `single_doorway_roofed` leaves the house pool.
   - No fit: the row is written `fallback: "<reason>"` and the game draws the built shape as today, but now it is counted (step
     7) and each such place is a model wish, not a silent hut. The course-gate hut (`building_fronts.py:185`, `"hut" if course`)
     goes through the same chooser with the place's facts (a courtyard takes no hut).
   - The game picks nothing: `EntranceModels.pieces_of()` and the client hash go; it draws the row's piece.
4. **One kind for a place: `SpaceKind.of(record)`** used by `space_rules.gd` and `layout_placement.gd` both: hand `icon` > hand
   `family` / `kind` > name words (`settlement_icon()` for every space, not only kind gate) > rule kind > room counts. `family:
   village` draws the village. `place_by_hand.py check` fails a line whose `family` and `icon` disagree, and warns (later fails)
   on evidence that quotes a placement word (corner, north-west, bigger, smaller, storey, numenorean, elven) no field carries.
5. **The land obeys the hand row** (FEAT.393 section 2 and step C; FIX.785's rule carried to its end). A row with a place goes
   to the socket stage; R10's scale band, FILL_MIN, R2/R4/R5 and the pad's cut/fill limits become land work or a note. Only "no
   ground" and "water under it" (unless `stands: on_water`, FIX.785 slice 2) refuse, and `tools/gem_fit.py` dry-fits every row in
   `quick_gate.sh`, so the branch is red, not the bake. `house_faults.KNOWN_NO_MODEL` is emptied and deleted. New rows in this
   step, each from its ticket's words: the way station L house (113719, NW corner, a third of the cell along N and W), the
   boathouse (21446 E, on water), 12861 S (a small stone hut near the south border), 93651 (a lower, thicker watch house, door
   west), 118836 E (a small hut at the bridge's east end), 107213 (the L house, if the user confirms which), the castle 5047's
   `culture: numenorean` with the numenorean-ashlar curtain.
6. **Props by the same rule** (ADR 0210 steps 2-5 and the review's F3-F6, as one step here).
   - Every kind's default spec is the thing it names: `throne` gets a throne piece (the chair leaves it); a contract test
     forbids a default piece of another kind's family.
   - `PropLooks` matches a piece on the baked facts (state, material, size, culture) with the same matcher as step 3; `state`
     broken / ruined / cold draws no fire or light part (a `lit: false` variant of hearth, brazier, torch).
   - Every asked prop ends in a fate written by the bake-time dry placement (`tools/props_drawn.py`): drawn (where) or dropped
     (why). Amount words (littered, countless) in a pocket room scatter on the room's real floor polygon, not the cell lattice.
     A ceiling-hung prop is clamped under the room's own ceiling.
   - Installed pieces with `decision: use` named by no rule, look or row are listed in the landing report (ADR 0152: report); the
     sign boards get their rule (`sign_trade` draws `ks2_sign_board_wall` / `ks2_sign_hanging_bracket`).
7. **The check that keeps it closed: `bake/hand_models.py drawn_faults()`**, called at the end of the bake and by
   `bake/verify.py`. See the contract tests. Its counts go into the landing summary: hand rows, drawn as told, fallbacks,
   props asked / drawn / dropped.

Deleted by the end: the five pick tables and the client hash pick, the five old model keys and gems_hand.json as a separate
file, `KNOWN_NO_MODEL`, the chair-as-throne spec. Size: L (steps 1-2 M, 3 M, 4 S, 5 M, 6 M, 7 S); one package bake for 5-6.
Order: 4 and 3 first if the user wants the visible cottages fixed before the migration (they need no new file).

### Standing rule: a hand-chosen model is never dropped (ADR 0216)

The user, 2026-12-02: "But why it then did not just MOVE it? Or print a warning?! We should never drop hand crafted models, unless
hand-dropped". No rule drops a building front's model: the seat moves it (building_fronts.lay(): its doorway at the least share,
`moved`, named in the census); only a hand front's `drop` (the user's words) stands none; there is no KNOWN_NO_MODEL; the release fails
on any front the game draws nothing at. Landed in fix/hand-models-kept with fix/front-row-keys (every read key reaches the game).

## Contract tests

Rules any correct map satisfies (no room lists, no goldens):
- **A named model is drawn.** For every hand row, the baked output names that piece at that place, within 0.25 unit and 1 degree,
  at its scale; none is `drawn: false`.
- **Hand rows lost = 0.** Between the previous release and this bake, no hand row goes from drawn to not drawn; a rule change
  that un-seats one fails the package with the list.
- **One spelling.** The forbidding test (step 2) at 0.
- **A model fits its place.** For every chosen (not hand) building: piece.storeys <= the place's storeys; a non-tower's height
  <= 1.2 x its width; its culture and state do not contradict the place's.
- **No silent fallback.** Every building row has a piece or a `fallback` reason; the fallback count only falls (a band).
- **Kind agrees with words.** No space whose `family` or name says village / town / camp draws the house icon.
- **Catalogue is matchable.** Every building piece has storeys, footprint, culture, material, state; every prop kind's default
  piece is of that kind.
- **Props.** asked == drawn + dropped-with-reason per room; hand lines dropped == 0; a prop with state broken / cold has no
  fire part; dropped words' props only fall.

## Verification on the user's rooms

After the package bake, off-screen pictures (one capture at a time), each judged on the whole room against the user's words:
- 9578 looking north and 9576 (REQ-51, MAPEDIT.1129): a one-storey small house. 4682 looking east (MAPEDIT.1114): no tower house;
  ask the user about "the building must be in THIS room" (a layout line).
- 12112 looking south (MAPEDIT.1116) and 104581 looking west (REQ-23): a village, not a cottage.
- 113719 (MAPEDIT.229): the L house in the NW corner, wings on N and W. 21446 looking east (REQ-49, MAPEDIT.1122): the elven
  boathouse over the water. 12861 looking south (MAPEDIT.1301). 14881 looking east (MAPEDIT.1273): a long hall or a recorded
  fallback with a model wish. 93651 (MAPEDIT.1320). 118836 looking east (REQ-72). 10332 looking east (MAPEDIT.1315): no stray hut.
- 119278 (MAPEDIT.1267): a throne. 9188 (MAPEDIT.1302): a broken, cold fireplace. 115709 (MAPEDIT.1000, REQ-15): bones over the
  floor, the hanged man under the ceiling. 9581 and one trade sign, e.g. 117078 (MAPEDIT.1130). 21 (REQ-58, REQ-59).
- 5047 / 5049 (MAPEDIT.1111): numenorean ashlar.
- Counts in the landing summary: hand rows drawn as told N of N; fallbacks before and after; cottage picks by piece before and
  after (the user's "what changed" census of 11-28).

## Covers

Items of this folder:

| item | room | what |
|---|---|---|
| REQ-41 | 5049 | the castle model shows lines above its walls (a model mesh fix, skill indemma-fix-models) | added 2026-12-02 |
| REQ-43 | 5049 | the castle model floor colour does not match the land | added 2026-12-02 |
| REQ-51 | 9578 | 5-storey house for a one-storey building (hash pick) |
| MAPEDIT.1129 | 9576 | the same house: "4 storey cottage ... almost never fitting" |
| MAPEDIT.1114 | 4682 | too many storeys east (the same piece); the "in THIS room" half is a layout line |
| MAPEDIT.1116 | 12112 | a village drawn as a cottage |
| REQ-23 | 104581 | west must be a village (its entrances: a layout line) |
| MAPEDIT.1273 | 14881 | a long hall drawn as a square cottage in the slope |
| MAPEDIT.229 | 113720 (113719) | the L house never used |
| REQ-31 | 107213 | place the L building here |
| MAPEDIT.1301 | 12861 | a small stone house, default shape drawn |
| MAPEDIT.1320 | 93651 | the watch house: lower, thicker, door west |
| REQ-72 | 118836 | a small hut right at the bridge's east end |
| REQ-12 | 11446 | scale the gate down |
| REQ-44 | 5567 | the castle a bit higher and bigger |
| MAPEDIT.1315 | 10332 | a stray hut for a courtyard east |
| REQ-49 | 21446 | the elven boathouse gone (with FIX.785) |
| MAPEDIT.1122 | 21921 | "should be elven": the same boathouse |
| MAPEDIT.1111 | 5047 | not numenorean (culture only in evidence) |
| MAPEDIT.1267 | 119278 | a chair for a throne |
| MAPEDIT.1302 | 9188 | the broken fireplace burns |
| MAPEDIT.1000 | 115709 | countless bones: none drawn |
| REQ-15 | 115709 | the hanged man in the ceiling (the "opening up" half: ways-up class) |
| MAPEDIT.1130 | 9581 | medieval signs: models installed, no rule |
| REQ-58 | 21 | a stalagmite drawn as a hanging thing |
| REQ-59 | 21 | the axes missing |
| MAPEDIT.1272 | 15125 | one building over two rooms (needs the row; the long model is a model request) |
| a51c8278ae4961a1ba3238662a068351 | 8344 | End of the Path: "this hunter hut does not scale at all when i zoom in and out" (picture keep/finds/request-pictures/a51c8278ae4961a1ba3238662a068351.webp) | near rule: a house scales with the view |
| 6cdecec3b0e321114224e2cba2176dfe | 8344 | End of the Path: "Ground under the hunter hut to the west flickers" (picture keep/finds/request-pictures/6cdecec3b0e321114224e2cba2176dfe.webp) | ground under a house flickers (same hut) |

Open map edits of the same kind in the backlog (titles shortened; rooms from their records; verify each when assigning):

| item | room | what |
|---|---|---|
| MAPEDIT.761 | 12133 | "Where is our L generated model for the causeway???" |
| MAPEDIT.1023 | 9714 | a mill: place the model, entrance west |
| MAPEDIT.837 | 16947 | the mill model on the border of its two entrance rooms |
| MAPEDIT.758 | 103154 | use the same dark chapel model as the western one |
| MAPEDIT.1185 | 5704 | this hut needs a better model |
| MAPEDIT.1244 | 17235 | the model's door 1 m in front of the house |
| MAPEDIT.247 | 108301 | the house entrance may take much more space |
| MAPEDIT.743 | 5426 | the entrance is a stonegate; stands like 2 storeys |
| MAPEDIT.973 | 13935 | the default huge stone gate instead of the palisade gate |
| MAPEDIT.1198 | 6161 | the cottage south: one house only |
| MAPEDIT.362 | 120663 | not a cottage, a small village |
| MAPEDIT.392 | 11995 | east is a small village |
| MAPEDIT.254 | 110537 | a village, not a tower |
| MAPEDIT.354 | 120599 | ruins of a village or town |
| MAPEDIT.1012 | 9096 | a fortress, not a village |
| MAPEDIT.1071 | 112245 | an orc camp icon |
| MAPEDIT.708 | 5583 | a ruined castle, not some buildings |
| MAPEDIT.1230 | 7304 | the house is ruins |
| MAPEDIT.562 | 15759 | a tower, not this icon |
| MAPEDIT.691 | 5284 | the tower should have a few storeys (also a FIX.785 row) |
| MAPEDIT.993 | 115505 | special models for these towers |
| MAPEDIT.999 | 115363 | a rock spire: replace the model |
| MAPEDIT.588 | 553 | inside a tree, drawn as a hut |
| MAPEDIT.890 | 121458 | a huge tree icon |
| MAPEDIT.891 | 121459 | a hollow trunk icon |
| MAPEDIT.575 | 17827 | a cave, not an indoors building |
| MAPEDIT.905 | 9559 | south mixes cave and house |
| MAPEDIT.1046 | 104784 | the icon is not clear (a tunnel) |
| MAPEDIT.875 | 101336 | "why is north some strange model?" |
| MAPEDIT.776 | 101329 | "why isn't 1n also a house?" |
| MAPEDIT.640 | 118148 | walls of logs, a village-like house |
| MAPEDIT.739 | 5409 | a hobbit village icon below |
| MAPEDIT.906 | 21821 | a much better city icon (a model request rides with it) |
| MAPEDIT.198 | 108350 | "LITTERED with decaying corpses ... and bones" |
| MAPEDIT.1235 | 118460 | the big black altar missing |
| MAPEDIT.964 | 101448 | the black altar: model and place |

Also to close with it: FEAT.393 (superseded by this ticket), FIX.785's remaining KNOWN_NO_MODEL rows (1151 E, 972 W, 5284 N,
7816 E, 110813 S), and the five hand models on rooms with "no plate on the land" (120664 E, 12855 E, 1647 N, 1732 S, 18798 N).

## Not this class

- MAPEDIT.1290 (13404): new information, "not a cave, its a noldor indoors": the room's kind and wall kit; a map edit.
- MAPEDIT.1269 (119310): the frozen pool wants a better model or texture: a model request, never worked.
- REQ-05 (3978): an iron gate beside a plain fence: the side's course at a gate; walls / doors class.
- REQ-07 (3975): "there could be more ruins": a plain request for props.
- REQ-41 (5049): "lines above the walls": the model's mesh; a Blender fix (skill indemma-fix-models).
- REQ-78 (13419): "a crude stone house actually": new information on the place's kind; a map edit (uses step 4's field).
- MAPEDIT.1272's long two-room model, MAPEDIT.1301's small stone house and MAPEDIT.1320's watch house, where no installed piece
  fits: model requests (skill indemma-request-model); their placement is this ticket.
- The 14 records staged as landed without work (1000, 1111, 1114, 1116, 1122, 1129, 1130, 1267, 1269, 1272, 1273, 1301, 1302,
  1315): the pipeline analyst's class; this ticket only fixes what they ask.

## Open for the user

1. REQ-31 (107213 Hidden Courtyard, "place the L shaped building we have here!"): answered 2026-12-02. The user: "there is
   some station or terminal, it should be placed in a similar L situation nea grey havens. There were tickets about it."
   So: the way station's L piece (`building:gamma-house-way-station`, installed as `icons_way_station_gamma`; MAPEDIT.229,
   FEAT.172, FEAT.393 section "Way station"), laid as there: wings along two sides of the room, in a corner. REQ-31 (still
   a request on the Worker) takes this answer when filed; step 5's hand row carries it.
2. Order: the visible cottages and villages first (steps 4, 3), or the record first (steps 1, 2)? Recommended: 4 and 3 first.
3. Not checked here: whether FIX.785's band counts the five "no plate" hand models; and room 21's lines (REQ-58, REQ-59) were
   judged from the pictures only.

## Handoff / resume

Updated: 2026-12-02 (coordinator)
Commit: none (filed from the root-cause run; analyst notes storage/rootcause-2026-12-02/findings/models.md)
Implemented: nothing yet; this record is the analyst's ticket as written.
Validation: none yet
Next action: the coordinator assigns a session; the Covers map edits point here.
Blockers / unverified: the analyst marked which backlog additions were found by title only; check them before closing any.

Slice 3a (2026-12-03, houses session): fix/one-chooser-fronts @ 65d29862d. house_spaces writes no way-in `model`; 111 rule rows migrated
(restore <storage>/houses-sides-1202/chooser-3a/deleted-space-models.json). The chooser (DoorLook.entrance_model()) picks every rule front.
Slice 3 (far law, ADR 0215 section 3): fix/far-law @ 2fdc2b4f1: buildings follow the trees' size_far, no hold.
Slices 2 + 4 (near rule): fix/near-size @ 00c62e465 (contains 3a): bake/building_size.py near_size() (0.8 of the plot, storeys measured
as the model's height over its door, the folk's door); 116 rule portal sizes migrated (restore <storage>/houses-sides-1202/near-size/);
the hobbit door row 1.4 - 2.3.
Slice 3b (parked until 2 + 4 land): fix/one-chooser-in-place: a room's `house_in_place` {icon, with}; Settlements.building_model() picks
with DoorLook.in_place_model(); 251 room models migrated (restore <storage>/houses-sides-1202/chooser-3b/).
The Shire rule (the Coordinator for the user, 2026-12-03: "not every hobbit house is a smial ... pick by the words (hole, burrow, bank,
smial -> smial; house, cottage, inn -> the hobbit house family)"): in SHIRE_REGIONS, DoorLook.house_look() gives `smial` where the words
match smial.HOLE_WORDS (the one list Settlements.is_smial() reads, "bank" added), `hobbit_house` for the house, cottage, inn and cabin
families and for a house with no word of its own; mill, barn, farm, tent and the rest keep their families. The pieces of `hobbit_house`:
Hobbit_Stone_Cottage, Hobbit_Thatched_Cottage, Hobbit_Low_Thatch (retagged from smial).
Still to price and do: step 3 "whole" (Fable's 2026-12-03 review): 3c building_fronts TOWER/HOUSE/GATE_PICKS and side_houses into the
one pool; 3d entrance_fronts.pick_piece() to the game's pick through found.json, house_waves VARIANTS/type_of() deleted.
Look questions for the user: the tree ways drawn as miniatures (1891 N and 7 more) show no tree model.
Slice 2 fix (w7 verify, 2026-12-03, 3a1fd3821): a rule's portal size is the layout's claim (`claim`: true), never the drawn box; the
116 sizes are back as claims (the layout had laid whole cells and pushed 118427 W and 13420 N off their floors). FIX.835: a slid front's doorway.
Slice 3b, H1 (Fable's night plan 2026-12-03): every model line of the hand layer says who chose it (21 traced to their tickets and specs
and noted); only place_by_hand.py, hand_move.py, geo_tool.gd and mapedit_batch.py write the layer, the rest through
place_by_hand.write_layer() (tests/test_fact_owners.py HandModels; facts row hand.model). The building chooser moved to the rooms layer
(DoorLook.building_model(); the map layer marks an in-place room IN_PLACE for the bake's pads).
Night plan order next: H2b (hand model receipts, ADR 0216 widened), then 3c with props_bake.frontage_look()/stable_pick() and
town_houses.TOWN_HOUSES added, one hash (`pool_pick(pool, key)`), then 3d.
Slice 3c-1 (fix/one-pool-3c): bake/model_pool.py pool_pick(pool, key), the one hash (the game's String.hash over the sorted pool),
owner of facts row building.pool_pick; building_fronts' TOWER/HOUSE/GATE/BURNED tables name looks (tower_<people>, ruined_tower_<people>,
city_gate_<people>, front_ruined_house, front_burned_house) whose models are the catalogue's (imported_pieces `entrance.looks`); crc32 and
md5 picks gone from building_fronts, side_houses and props_bake (forbid; house_waves known until 3d). Visible: 13 frontage houses swap
between their two looks, 4 Shire town rows start on another hobbit house; towers, gates, ruined houses none
(<storage>/houses-sides-1202/pool-3c/variant-changes.json). Left for 3c-2: side_houses' 6 town-kit files and props_bake's rules looks
into the one catalogue pool; town_houses.TOWN_HOUSES (empty, its models requested) to a look.
3c-2: option A (the Coordinator, 2026-12-03): props_bake.frontage_look reads building.pool_pick; one catalogue is FEAT.474.
Slice 3d-1 (fix/one-pick-3d): a way in's piece is picked once, in the edge bake: DoorLook.portal_of() writes the portal's
`entrance_piece` (DoorLook.pick_piece(): the look's pool, String.hash of the place's stored seed, SpaceSchema.seed_of()); in_place_model()
uses the same pick. bake/entrance_fronts.py reads it (piece_of_way()) and lost pick_piece(), numbers() and seed_of() (forbid). The real-edges
tests wait for the bake (the shipped edges have no entrance_piece yet). 3d-2, priced apart: house_waves' census without models
(type_of(), VARIANTS, ELVEN_VARIANTS, HOBBIT_HOMES and their crc32; the census types decide icon, size and refusals).

Slice step 2 (2026-12-03, branch fix/chooser-types): the census's types into the one chooser. Huts take house looks, a house is read by
its own rooms' names (EdgeWays `own_names`), the census's ruin words (HOUSE_RUIN_WORDS), Treehouse / larger hobbit holes / temple tagged;
a building in place always takes a model (3b had drawn none for 233 of 258: the descriptions' "road", "path" read as no building).
Migration rule (approved by the Coordinator, 2026-12-03, following ADR 0216 "never drop hand crafted models"): a line drops its model only
where the one chooser picks that same model; every other keeps it with a note of who chose it (rooms: 35 dropped, 223 kept; the 111
space lines: 23 drop, 88 keep once fix/restore-house-models merges). Waits on the trial bake's 30 before/after views
(<storage>/houses-sides-1202/step2/views.md); then 3d-2 deletes type_of, VARIANTS and their crc32.
Regression on w7 (the laptop's after views, 2026-12-03): step 3a deleted the 111 space `model` lines the waves wrote, and the one
chooser (DoorLook.entrance_model()/house_look()) then drew generic huts and sheds: 972 W Small_Cabin, 1896 N Hobbit_Two_Wing, 580 S
Village_Timber, 2840 N Hobbit_Stone_Cottage, 17882 W the Treehouse (gone). fix/restore-house-models puts the 111 back (their FEAT.271
evidence kept; the waves still write none) and drops 3a's OneChooser ratchet until the chooser picks as well. Step 2: the census's
types (type_of(): Treehouse, Hobbit_Two_Wing, Village_Timber, Farmhouse...) move INTO the one chooser with their pools; only then do
lines lose their model, with before/after views first. 3b, H2b and 3c-1 are held (the Coordinator).
Lesson (the Coordinator, 2026-12-03): a migration that deletes hand or hand-layer lines needs its before/after views BEFORE it lands.
Slice H1 (2026-12-03, branch fix/chooser-types, ADR 0232; Fable's review, the Coordinator's decision): a rule's model lives in the house
census, data/overlays/house_census.json (OverlaySchema.HOUSE_CENSUS_LAYER, right under the hand layer in MapOverlay.DEFAULTS), written only
by tools/house_waves.py write_census(). `house_waves.py --census-move` moved 223 room `house_model` lines (the step-2 223, mume:3790258's
house_inside words staying on its hand line) and 102 space `model` lines (the restore's 88 and the 14 legend homes write_apart() had put
under the user's "legendhome" words) out of layout_hand.json, dropped the 23 the chooser draws alike, and took the 111 `model` keys out of
tools/place_by_hand/houses.json. Pictures do not move (<storage>/houses-sides-1202/h1/: probe_models before/after identical for 223 rooms,
102 spaces and the whole map's house_models; the 23 dropped: the chooser's fresh pick is their own file, 23/23; space_dump --all identical;
room_fingerprint 0 of 339 rooms differ). place_by_hand.who_chose() is the closed list (a MAPEDIT or FIX id, the user's words, `by`; a rule's
words never) and write_layer() refuses the rest; FIX.736's wave_written()/waves_model() deleted; write_apart() writes the census. Model pick:
a declared mirror, DoorLook.pool_pick() and model_pool.pool_pick() held to tests/fixtures/pool_pick.json on both sides; building.in_place_model
moved to stage 4 (the game reading the record: FIX.849). entrance_models_smoke (now tier map) reads the drawn nodes: 12 lines drawn nowhere
before and after (FIX.851, tests/drawn_models_ratchet.json). The rest of the rule output in the hand layer: FIX.850. The 16 moved room lines
whose census row is no longer `in place` (their model kept as moved): 9 refused rows (A Small Garden fp:13ec924502f8, fp:1fbce660c853,
fp:a4acf387f558; Josie's Smial fp:28b4735502d8; Earthen Cottage mume:11999839, mume:16086090, mume:5079313; Old Pantry mume:12950900,
mume:2273859) and 7 rooms of `apart` legend homes (Entranceway fp:7aadcb5a49a4, fp:7f8bc5389a83, fp:8bd96b44e114, fp:94c83e8ed808;
Colourful Study fp:b362b1a6fa8f, fp:cf04d5e50fca, fp:fb6dab6fee0c) (<storage>/houses-sides-1202/h1/refused-rows.txt).
Slice moved-front-floor (2026-12-03, branch fix/moved-front-floor): 7816 E's Ruined_Cabin, drawn nowhere in the pictures, was drawn
INSIDE the land: the bake's `moved` last resort (ADR 0216, no seat laid) stood its front on the side line at the floor (77), its body
beyond the line where the land climbs from 80 to 90 (window-built trace: <storage>/houses-sides-1202/moved-7816/FINDINGS.md). Fix at the source:
bake/building_fronts.py before_face(): a moved front with a face beyond the line (land more than FACE_KEEP 1.0 over its floor under
its box) stands inside its room before the face (`inside`, `back`), clear of the core and of other houses; on open land or water it keeps
its doorway. Drawn check: building_fronts_census `land_over_base`, building_fronts_smoke fails a moved front buried more than 1.5
(red only for 7816 E on the bake before this branch: NEEDS BAKE). Pictures of 7816 E and the H2b five after the package's bake.
Slice O1 (place.people, 2026-12-03, branch fix/place-people; ADR 0231): who built a room has one owner, bake/folk.py, the release's
people step before every Godot step (slice 1: the Python readers); slice 2: the game and the Godot bake steps read it through PlacePeople
(--people on bake facts, edges, ways), MapOverlay.place_culture/area_culture and WallKitRule.culture_of deleted and forbidden; the six tree
houses' culture lines in readings.json; drawn check tests/place_people_drawn_smoke.gd (needs the bake). Lands after H1, both slices in one
package. Hand-over: <storage>/houses-sides-1202/o1/PLEASE-LAND-draft.md.

Slice 4 + 3-storeys (2026-12-04, Worker C, branch wide5/blue-mountains; the Coordinator's go, option A): step 4, one kind for a place:
tools/found_gd/rooms/space_kind.gd SpaceKind.of() (facts row space.kind) decides a space's icon, first rung that speaks: a hand's icon, a hand's
settlement family (data/vocab/space_kinds.json: village, town; the hand's layout families house, cave, tower, legend... do not draw), its name's
settlement noun (village, hamlet, town, city; over a house or a hut only: RuleSettings' farm / row / homestead words would make Farm House a
village, its camp words a cave a gate), the rules' icon, the rooms' guess. LayoutPlacement.describe() calls it (icon, icon_by, new icon_rung);
SpaceRules' gate rung calls SpaceKind.settlement_icon() (moved, forbid). Visible: Hidden Village (12112 S, MAPEDIT.1116; the hand line and the
rules' In a Hidden Village), Farmyard (104576 E, by REQ-23's 104581), Beorn's Farmstead (115027 E), Elven Village of the Grey Havens (1616 W),
Jasper's Tavern (11969 E), Elven Village (1597 N), Inside a Long Ruined Village (13610 E) draw the village. `place_by_hand.py check --kinds`
fails a hand line whose settlement family and icon disagree, warns (83 today) on evidence quoting a placement word no field carries.
Step 3, fit by storeys: `entrance.storeys` on the 31 pieces of the house looks (imported_pieces.json, read from their boxes); DoorLook.fitting()
(mirror bake/model_pool.py fitting()) keeps the pieces of no more storeys than the place (the edge's new `storeys` fact, the layout's levels),
else the look's lowest, named on the portal as `entrance_fallback` (counted, never nothing: ADR 0216). Visible on one-level places: the town
cottage's medieval and timbered houses (117669 N, 1906 W) give way to the cosy cottage, the two-storey elven house to the elven cottage (1736 E,
8048 N), the tall ruined house to the ruined cabin or stone cottage (4644 N, 9104 E); inns (both pieces two storeys) and the mill keep theirs
with a fallback note (model requests: a one-storey inn, a one-storey mill). Drawn checks in tests/portal_icons_smoke.gd entrances() (NEEDS BAKE
for the storeys half). Not done: 3d-2 (house_waves type_of/VARIANTS), the course-gate hut through the chooser, in_place_model() by storeys.
Question for the user (ratchet tests/space_kind_ratchet.json, 6, may only fall): six hand villages carry a hand icon that disagrees with
their family, kept as drawn (the hand's icon wins): Centre of a Village (112891 W, house), Middle of a Camp (118483 W, hut), Secluded
Village (12780 N, hut), The Burned Down Village (8839 W, house), The Inn at the Last Bridge (5550 S, house), Trail to a Farm (120307 E,
house). For each: keep the house/hut (drop `family: village`), or draw the village (drop the icon)?
Visible too: the four hand villages that had no icon lose the house piece the bake gave them (a village has none) and draw the village;
Middle of a Camp and The Inn at the Last Bridge (one level) leave the two-storey ruined house for a one-storey ruin. portal_icons_smoke is
red on the shipped bake for exactly these six (NEEDS BAKE); views list: <storage>/houses-sides-1202/wide5/FIX797.md.

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-12, request 4fc2b772d5749cfd5c23b5c4cefc7eae, 2026-12-01 20:54, room At the Outer Castlegate (11446): "very impressive! But i'd scale the gate down a bit. right now it is bigger then the rest of the castle items"; picture <keep>/finds/request-pictures/4fc2b772d5749cfd5c23b5c4cefc7eae.webp.
- REQ-15, request 388b8c30f59679a1632eb429bdf9951f, 2026-12-01 20:59, room Sinister Burrow (115709): "Not quite as expected. The hanging man is half eaten by the ceiling. ANd there is an opening up"; picture <keep>/finds/request-pictures/388b8c30f59679a1632eb429bdf9951f.webp.
- REQ-23, request 58f38784fc241b30ae4babe9a3fb4dc9, 2026-12-01 21:11, room Trail near a Village (104581): "west must be a village, with entrances from W, E and N, but not S."; picture <keep>/finds/request-pictures/58f38784fc241b30ae4babe9a3fb4dc9.webp.
- REQ-31, request 18e87ba04657e8d58bd66c4066eb587a, 2026-12-01 21:20, room Hidden Courtyard (107213): "Also, place the L shaped building we have here!"; picture <keep>/finds/request-pictures/18e87ba04657e8d58bd66c4066eb587a.webp.
- REQ-41, request 2ba1e459fa9e04587889b6eeaeeac6b6, 2026-12-01 21:35, room Before the Castle Gate (5049): "the model needs some fixing. Blender it? See this lines above the walls?"; picture <keep>/finds/request-pictures/2ba1e459fa9e04587889b6eeaeeac6b6.webp. New to this ticket: the castle model shows lines above its walls (a model mesh fix, skill indemma-fix-models).
- REQ-43, request 42c20af48815205891f463c462f71809, 2026-12-01 21:36, room Before the Castle Gate (5049): "may be the floor needs to go too. it's just too different colour"; picture <keep>/finds/request-pictures/42c20af48815205891f463c462f71809.webp. New to this ticket: the castle model floor colour does not match the land.
- REQ-44, request 8e7e5cb2ca077dc5ddae26856fcd4bae, 2026-12-01 21:38, room Before the Gate (5567): "It could be a bit higher and a bit bigger, i guess. i mean the castle. The boulder south if bigger then the castle."; picture <keep>/finds/request-pictures/8e7e5cb2ca077dc5ddae26856fcd4bae.webp.
- REQ-49, request 0a51c29c11b2a0780597984b9b5b87af, 2026-12-01 21:46, room Southward Bend in the River (21446): "WTF. We generated a nice elven boathouse and I saw it placed in game. Now it's gone again. WTF. FABLE THIS TOO"; picture <keep>/finds/request-pictures/0a51c29c11b2a0780597984b9b5b87af.webp.
- REQ-51, request e5039a7a011a0b62b08ea552477e5887, 2026-12-01 21:48, room Bee Farm (9578): "Ok, this is not funny. This is a one storey, small building to the north. How is it getting a like 5 storey building assigned? How is this happening? Fable list of bugs again"; picture <keep>/finds/request-pictures/e5039a7a011a0b62b08ea552477e5887.webp.
- REQ-58, request 4c84d194f52235a7d53e6fd9cd902d62, 2026-12-01 22:00, room Felak Baruk (21): "thats not the way to use the hanging thing. description even states its a STALAGMITE. Fable it"; picture <keep>/finds/request-pictures/4c84d194f52235a7d53e6fd9cd902d62.webp.
- REQ-59, request 313e632ee110289e83d9727ffb61adff, 2026-12-01 22:01, room Felak Baruk (21): "and where are all the axes????"; picture <keep>/finds/request-pictures/313e632ee110289e83d9727ffb61adff.webp.
- REQ-72, request db1c72a040424b7b5b4b4c0b856f58f2, 2026-12-01 22:27, room Covered Bridge over Loseithel (118836): "this eastern entrance should be a small hut RIGHT next to the bridge on the eastern side"; picture <keep>/finds/request-pictures/db1c72a040424b7b5b4b4c0b856f58f2.webp.

## Covers (2026-12-02)

Open P1 fixes that are cases of this ticket (each carries `covered_by: "FIX.797"`); its proof checks each one's acceptance:

- FIX.483: Grey slab door retired as a default way-in: too big, wrong material, does not open (12780, 13351, 12998, 12864
- FIX.526: The Moria-gate stone used as every rock-wall way in; set high on the slope with nothing beyond (113001 Rocky D
- FIX.528: Legend home outside a town drawn as a giant cell-sized house on a hilltop (1878 Road to the Grey Havens: the w
- FIX.702: Houses: 5 house fronts draw no model (release verify 'houses on the land, no_model'): 18265 W, 21446 E, 5284 N
- FIX.736: Layout hand house models never take the newer model house_waves gives (24 rooms)
- FIX.785: A house with no seat gets no model: the bake drops a hand-named house model silently (7 rows: 21446 the elven 

Slice 5 (2026-12-05, branch wide5/bm-followup): the hand's icon wins, as a rule. The user, via the Coordinator, on the six hand villages
whose hand icon (house, hut) disagreed with their family (village): "Keep mine, i guess." Decision: SpaceKind.of()'s top rung is the
hand's icon, over the hand's family (the same "hand wins" order as hand models, ADR 0216). tests/space_kind_ratchet.json is deleted (no
exceptions list): tests/portal_icons_smoke.gd skips a space whose icon came from the hand's own icon; tools/place_by_hand.py check --kinds
lists a family/icon disagreement as "HAND ICON WINS" and passes. portal_icons_smoke was green on the wide bake (dab6a89ba).

Slice 6 (2026-12-05, Worker W1, branch wide5/bm-followup; Fable review 2026-12-05 section 2, new paths 1 and 2): SpaceKind.of() is the one
writer of a space's icon. Its rungs are now legend's home, hand's path, hand icon, hand settlement family, rules' icon, rooms' guess, and a
forest's way in (over a rule's or the rooms' house/hut/cave/door/gate, drawn as a portal). LayoutPlacement.take_kind() is its one caller
and the only line that writes a layout record's icon (describe() before place(), again after place() for the display); describe()'s path,
LEGEND_DOOR and thicket overwrites and forest_portal_only() are deleted (rungs now). LocalSpaceRoot.free_door_as_hut() and
PlaceFronts.icon_record() draw from a `shown` copy (a portal's look) and no longer rewrite the space record. One name rule:
SpaceKind.named_icon()/named_over() over data/vocab/room_words.json space_kind.VILLAGE_NAMES / TOWN_NAMES (plain nouns); settlement_icon()
uses it and RuleSettings' village_names/town_names are deleted (code and rule_settings.json). SpaceRules.kind_of() stores
named_over(name, icon), so found.json's icon is what the layout draws and the old "words" rung over the rules' icon is gone. RulesHash:
space_kind.gd hashed, the two lists in RULE_WORDS, RULES_VERSION 13: found.json is stale until `tools/found.gd run` + accept (NEEDS BAKE).
facts.json space.kind forbids `record/space/rec["icon"] =` outside layout_placement.gd and space_rules.gd, and `(village|town)_names`.
Drawn changes (a scratch probe of the old decision against the new, 1419 spaces; <storage>/houses-sides-1202/wide5/W1-icon.md): on the stored found.json one, Elven Village (space:elven-village-2)
village -> house until found.json is refreshed (the old words rung corrected the rules' house); `tools/found.gd run` proposes 4 changes:
Inside a Small Village, Elven Village, In a Hidden Village house -> village (drawn village already) and Gates of a Ruined Farm
village -> gate (farm is no settlement noun; the one real change once accepted).

Slice 7 (2026-12-05, branch wide5/bm-followup; Fable review 2026-12-05 section 2): one storeys rule for every pick of a look's pool.
Decision: filter, not delete. The bake knows a place's storeys (entrance_fronts.levels() of the edge table's frames: the count the edge
bake writes as the portal's `storeys`), so building_fronts stamps each front's `storeys` by its space and every bake pick (towers, city
gates, ruined and burned houses) goes through model_pool.pick(storeys=) -> model_pool.fitting(), the rule DoorLook.fitting() picks the way
in by. One rule, held by shared rows: tests/fixtures/pool_fitting.json, run by tests/test_entrance_fronts.py (model_pool.fitting()) and
tests/entrance_models_smoke.gd (DoorLook.fit_by(), the pure core DoorLook.fitting() now calls). facts.json building.pool_pick forbids a
bake `model_pool.pick(` without storeys. The census line gains `storeys_fallback` (counted, never silent). No front's pick changes today:
every piece of the looks building_fronts names carries no storeys (stands 1). Storeys against the box: tests/test_entrance_fronts.py checks
entrance.storeys == building_size.storeys_over_door() wherever the catalogue measures the door (27 of 31); houses_elven_cottage disagrees
(stored 1, door ratio 4.08 reads 2) and is held as a hand reading in the test, a question for the Coordinator (kept as slice 4 drew it).
Not done: DoorLook.in_place_model() by storeys (no layout storeys where building_model() runs); p1_house_ruined says no storeys.

Decision (2026-12-05, the Coordinator, a single model, no user question): houses_elven_cottage stays 1 storey, hand-read
(tests/test_entrance_fronts.py HAND_READ, with the reason), the elven house's low piece; no hash between the elven pieces. bake/building_size.py's
comment no longer calls every elven house two storeys (78b494474).

Slice 6a (2026-12-12, branch fix/chooser-types, updated 2026-12-15). PropLooks.unlit reads unlit_states
in data/props/rules.json. MapProps.dress skips flagged procedural fire parts after appearance swaps.
MapProps.kit_piece and PropLights.attach consult that decision for kit flames, fallback flames, glows and lamps. Exact and arranged slots carry the item state.
tests/test_props_unlit.py checks the fire flags and the bake's state vocabulary.
Half of MAPEDIT.1302 (9188 N): no fire in a broken hearth, held by
tests/props_unlit_drawn_smoke.gd. The other half, a broken hearth model (the whole stone hearth still stands), waits on the request prop:fireplace-ruined-broken.
Plan for the rest (cause -> slice -> mapedits), 2026-12-12: causes 1, 2, 3 (partly), 5 landed in slices 3a-7 and wait for pictures
(MAPEDIT.1114, 1116, 1129, 1273; REQ-51, REQ-23 closed by their pictures, not by new code). Still to do, smallest first:
6b throne default of a throne's own kind (needs a generic throne piece: model request, question to the user is on the board), closes MAPEDIT.1267;
6c sign rule `sign_trade` over `ks2_sign_board_wall` / `ks2_sign_hanging_bracket` (needs the emblem on the board: game code and a picture), MAPEDIT.1130;
6d asked-and-dropped props get a fate (`tools/props_drawn.py`), MAPEDIT.1000, MAPEDIT.198; 5 rows from the ticket's words (113719, 12861, 93651,
118836, 21446) through the hand rows, MAPEDIT.229, 1301, 1320, REQ-72, 1122; 6 `culture: numenorean` field for 5047, MAPEDIT.1111.
