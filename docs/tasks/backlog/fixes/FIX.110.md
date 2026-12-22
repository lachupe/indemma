---
id: "FIX.110"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.110"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1412-1416"
closed: "2026-11-02"
---

# FIX.110 A crate stands on the character at Armazac's Entrance (1761, Forlond)

## Current triage

Character-obscuring crate is not a normal prop per golden; obtain/reproduce current model identity before moving random props.

Evidence: ["TODO.md:1412 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1412–1416

- **FIX.110 A crate stands on the character at Armazac's Entrance (1761, Forlond)** (F M · U M · I L · C S) *seen off
  screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/FIX59-1761-before.png); not chased*. In the play view of 1761 a large wooden crate or
  shed prop stands at the room's middle and hides the character. A prop's place, or a prop too large for the room.
  **Looked at 2026-10-09:** the props golden holds no prop for 1761 (fp:d9d4a4798b9f), so the crate is no prop of the
  room's words or seed: a way's or a place model's piece. Wants a picture to name it.

## Handoff / resume

### 2026-10-15 night-props (branch night/props): named, not fixed (the fix is in another worker's file)

**What it is:** not a prop. Headless build of 1761 with the shipped layers (scratch probe): the room has no Props node
at all; the only thing standing inside it is **street frontage**, `Frontage/Building_hovel`
(`EA03_Village_AnimalBreeding_Hovel_01a.fbx`, the hamlet set), backed onto the closed **south** side: x -2.2..2.2,
z 3.3..8.0, 4.4 tall. Seen from the default camera (yaw 0, from the south, pitch 0.8) a 4.4 tall block whose front is
3.3 from the middle covers the character standing in the middle: the "crate or shed on the character".

**Why it is there (cause):**
1. `MapRoomView` (src/runtime/rooms/map_room_view.gd:349-350) gives a CITY room under the sky frontage when
   `MapPresentation.street_like()` (tools/found_gd/rooms/map_presentation.gd:1593, STREET_NAME at :1565) matches its name: the
   word list includes "entrance", so "Armazac's Entrance" (an elven mage's marble door, an elven guard) is a street.
2. `build_frontage()` (map_room_view.gd:3417) chooses the set by **region only**, `TownKit.frontage_for(region)`
   (src/runtime/rooms/town_kit.gd:214), which gives none in the elven regions. 1761 has no area in the map, so its region is
   "" and the set is HAMLET (hovel, woodshed, outhouse, cubby), though the room's own culture is elven
   (`things_culture` "elven", from its readings). The Grey Havens' rooms with an area (1612) already get none.

**Proposed fix (one line, not made: `src/runtime/rooms/map_room_view.gd` is claimed tonight by night-ground):** in
`build_frontage()`, no frontage where the room's own culture is elven, the same as an elven region:
`var choices: Array[String] = [] as Array[String] if things_culture == "elven" else TownKit.frontage_for(region)`
(or pass the culture to `frontage_for()`). It removes the hovel at 1761 and in any other room whose readings say
elven builders outside the named elven regions (not counted). Check: a focused smoke building 1761 with `--map=` and
asserting no `Frontage` child; the props golden is unaffected (frontage is not a prop).

**Also found (a separate question for the user, not done):** any frontage building on the side nearest the camera
hides the character the same way, in every street room whose closed south side drew one: frontage is not in the side's
wall group, so it does not fade with the wall (`Chamber.update_wall_visibility()`, src/runtime/rooms/chamber.gd:45). Fading a
side's frontage with its wall, or keeping frontage off the side the default camera looks from, would follow the
standing "keep everyone in the player's room in view". Needs a decision (fade, or no building on that side).

Next action: whoever holds map_room_view.gd applies the line above (or hands the file over); then the look at 1761.

### 2026-10-15 night-places (branch night/places): fixed as proposed

**Fix:** `TownKit.frontage_for(region, culture)` (src/runtime/rooms/town_kit.gd:216) gives no frontage where the room's own
builders are elven (`culture` "elven", from its readings), as for the elven regions; `build_frontage()`
(src/runtime/rooms/map_room_view.gd:3418) passes the room's `culture` (the builders, so a defiled elven room gets none
either). Armazac's Entrance (1761) builds no `Frontage` building now.

**"entrance" in STREET_NAME (tools/found_gd/rooms/map_presentation.gd:1587): kept.** 19 CITY rooms are street-like by "entrance" alone;
the indoor ones (Entrance Hall 77, 3932, 97059, 116181, the Library 3917) are already kept out by the sky/roof checks
before street_like() is asked, and the open ones are entrances out of doors where frontage is right (Entrance to the
Village 5428, Entrance to a Village 13228, Entrance to the Westhill 117667, Entrance to the Ruins 120599). Dropping
the word would take frontage from those to cure what the culture now cures.

**Test:** tests/region_smoke.gd (map) builds 1761 over the shipped layers: its culture reads "elven" and it has no
Frontage building (red before: `Building_hovel`); `frontage_for("", "elven")` is empty and `frontage_for("")` is not.
`./run.sh --headless --script tests/region_smoke.gd -- --map=/home/db/mume/adra.xml`: ok, 644 checks.

**Look at:** Armazac's Entrance (1761, Forlond), from the default camera: no hovel on the south side, the character
in view. **Still the user's question (not done):** frontage on the side nearest the camera hides the character in
any street room (it does not fade with the wall, src/runtime/rooms/chamber.gd:45): fade it with its side, or no building on the
side the default camera looks from?

### 2026-10-15 night-props2 (branch fix/props2): frontage fades with its side

**The user's decision (2026-10-15):** "Yes, building should fade too."

**Fix:** `Chamber.fade_with_side(side, piece)` (src/runtime/rooms/chamber.gd): a piece outside a side's wall group joins that side's
fade (`side_followers`); `update_wall_visibility()` fades a side's followers with its own pieces, exactly when the wall
does (the same plane test), skipping one freed since. A follower with a `material_override` (the town pack's palette
material) goes see-through like the wall; one with its own textures (our Meshy buildings) is hidden while faded, as a
side's band of trees is. `MapRoomView.place_building()` (src/runtime/rooms/map_room_view.gd) registers every frontage building
with the side it backs onto. The `Frontage` node stays where it was (MapProps.occupied(), local spaces and tests read
it).

**Test:** tests/region_smoke.gd (map) check_frontage_fades(): the first street with a building (room 1918, a cozy
cottage, on the run here), the camera beyond the building's side looking down at the middle: wall and building both
faded; from across the room: neither. Red before (the building was no follower of its side). 650 checks, ok.

**Not done (not frontage):** a reading's `hut`/`barn`/`house` stood against a side is a prop (Props node, place `wall`),
not street frontage, and does not fade with the wall; it can hide the character the same way. Say if it should.

**Look at:** any street room with a building on the side the camera looks from, e.g. Inside the Small Village of Frogmorton (1918, the Shire), in the
default view: the building goes see-through (or away) with the wall, the character in view. Armazac's Entrance (1761)
has no frontage since night-places' fix.


## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
