---
id: "FIX.186"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.186"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.186 — Two room occupants on one spot: an inn's keeper spot is given to every 'merchant' too (Crown of Arnor Inn)
## Goal and scope

User report (2026-10-14, relayed by the coordinator): two mobs take the same spot. Screenshot (kept, not in the
repo): `/home/db/mume/storage/mob-spots-2026-10-14/crown-inn-two-mobs-one-spot.webp`. Room: The Crown of Arnor Inn,
map #3926 (mume:13131583), Fornost, night. Room list: "An old innkeeper stands here, talking to some guests.",
"Melrandir the Elf, holding an engraved warhammer, is sleeping here." (a player), "A sturdy pack horse is standing
here.", "A wealthy merchant is slowly strolling around here.", "A simple servant quietly walks around, performing
his duties." In the picture only the pack horse and ONE man are visible, and the man's plate is two names drawn over
each other ("Innkeeper" and "Merchant").

Owned paths for the fix: `src/runtime/world/room_occupants.gd` (stand_point / relayout), `src/runtime/features/notable_mobs.gd`
(default_spots), `tools/found_gd/layout/room_layout.gd` (ROLE_WORDS), a new smoke.

## Cause

The innkeeper and the merchant are both sent to **the same role spot**, by design of three pieces that together
stack them exactly:

1. The room's map flags give it one role: `<mobflag>RENT</mobflag>` -> `innkeeper`
   (`MapPresentation.keeper_roles()`, `tools/found_gd/rooms/map_presentation.gd:1691-1704`).
2. `NotableMobs.default_spots()` lays the innkeeper's spot (`RoomLayout.keeper_spot`) and then, through
   `SHARED_ROLES = {"shopkeeper": "innkeeper", "innkeeper": "shopkeeper"}` (`src/runtime/features/notable_mobs.gd:51`), gives the
   **shopkeeper role the very same point** (`notable_mobs.gd:448-451`: `spots[shared] = spots[role]`). The intent was
   "an inn's shopkeeper": one keeper whichever word names him.
3. `RoomLayout.role_of()` (`tools/found_gd/layout/room_layout.gd:590-605`) reads "merchant" as a shopkeeper word
   (`ROLE_WORDS["shopkeeper"]`, `room_layout.gd:61`). "A wealthy merchant is slowly strolling around" is a walker,
   not a keeper.
4. `RoomOccupants.stand_point()` (`src/runtime/world/room_occupants.gd:549-551`) returns `role_spots[role]` for **every**
   occupant of that role, with no offset per occupant, and `relayout()` skips role holders entirely
   (`room_occupants.gd:645-646`), so nothing ever spreads them. Innkeeper and merchant stand on one point; their
   nameplates (`src/runtime/bodies/nameplate.gd`) are drawn at the same height there, hence the overprinted "Innkeeper"/"Merchant".

More than two can stack: every occupant whose name has a word for the innkeeper or shopkeeper role goes to the one
point. The live capture of that visit (`captures/live/all-2026-10-14-230826.log`, 23:37:31-23:41) shows merchants
coming and going in pairs (ids 9 and 11 at 23:38:37, 10 at 23:39:00 and 23:39:20, 7 and 8 at 23:40:27-30): at those
moments two merchants and the innkeeper, three figures, stood on that point. A second innkeeper/host/barmaid would
join them too. The same happens in any shop with a bartender, any inn with a smith/baker/merchant/vendor passing
through, and any guild with a "hunter", "knight", "warrior" or "archer" mob in it (guildmaster words).

The servant ("servant", no role word) and the sleeping Melrandir (a player, no role) are laid out by `relayout()` on
the free floor, not on the keeper spot; they were not visible in the picture for another reason (off the shown part
of the floor or hidden behind the man/bench). The target ring under the visible man while Melrandir is the target
suggests Melrandir's lying figure may be near or under that point; that is **not verified** (no runtime probe was
run) and should be checked while fixing.

## Proposed fix

- One keeper per spot: in `stand_point()` / `relayout()`, give the role spot to one occupant per role only (the
  first in MUME's order, or the one whose name says the role's own word, e.g. "innkeeper" beats "merchant"); the
  rest are laid out with everyone else.
- A shared role (`SHARED_ROLES`) should not seat a second keeper on the same point: if both roles have holders, the
  shared role takes the next `KEEPER_LATERAL` offset (as different flagged roles already do), or a holder of the
  shared role is laid out normally.
- Do not read walkers as keepers: either drop "merchant" (and "trader", "vendor", "pedlar") from
  `ROLE_WORDS["shopkeeper"]` when the room's flags do not say shop, or treat a name/line with "strolling",
  "walks around", "passes by" (and the database's non-keeper flags) as no keeper.
- Safety net: a minimum spacing between figures' stand points (PERSON_ROOM, `room_occupants.gd:75`) applied to
  role holders too, and nameplates that do not overlap (stack or offset plates whose screen rects meet).

## Acceptance

- At the Crown of Arnor Inn (3926) with the innkeeper, a wealthy merchant, a servant, a sleeping player and a pack
  horse, all five are visible as separate figures, no two stand within PERSON_ROOM of each other, and no two plates
  overlap; the innkeeper keeps his keeper spot.
- Two merchants and the innkeeper together: still separate.
- A shop's real keeper keeps his spot; a guild's guildmaster keeps his.

## Validation

- A mapless smoke: a RENT room's role spots, RoomChars set with innkeeper + merchant + merchant + servant + a
  sleeping player; assert pairwise stand_point distances >= PERSON_ROOM and that only the innkeeper is on the spot.
  Red on main, green with the fix.
- `tools/quick_gate.sh <new_smoke>` plus the existing occupants/notables smokes that cover keeper spots.
- Live: the Crown of Arnor Inn (user).

## Decisions and evidence

- Investigation 2026-10-14 (branch records/lamps-horse-info), from the screenshot, the live capture and the code; no
  Godot run.

## Handoff / resume

Updated: 2026-10-15 (night-occupants, branch night/occupants)
Implemented: one figure to a keeper's spot. `RoomOccupants.spot_role()` (`src/runtime/world/room_occupants.gd`, used by
`stand_point()` and `relayout()` in place of the bare `role_spots.has(role_of(...))`) gives each spot point one
holder: a figure whose room line says it walks about (`WALKER_LINES`: "strolling", "wandering", "walks around", ...)
holds none; of several for one point (shared innkeeper/shopkeeper spot) the one whose name says the role itself
(`keeper_rank()` 2: "innkeeper", or a remembered role) beats a trade word ("merchant", rank 1), then MUME's order.
The rest are laid out on the floor with everyone else. `ROLE_WORDS` and `SHARED_ROLES` are unchanged.
Validation: new `tests/occupant_spots_smoke.gd` (mapless): the Crown of Arnor Inn's five (innkeeper, strolling
merchant, servant, sleeping Melrandir, pack horse), then a second merchant, then a merchant listed before the
innkeeper, and a shop's weaponsmith with a wandering pedlar. Red on main (merchant and innkeeper 0.00 apart),
green now (nearest two 1.25-2.15 apart; only the keeper on the spot).
Not done: the plate-overlap safety net (plates are not pushed apart; with the figures now apart they should not
meet, unverified). Where Melrandir and the servant stood in the screenshot was not probed.
Status then: needs-verification. Look live: the Crown of Arnor Inn, Fornost (map #3926, mume:13131583) with merchants
about; also any guild/shop with a passing hunter/knight/merchant.
Proposed changelog: FIX.186 an inn's innkeeper and a passing merchant no longer stand on one spot.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
