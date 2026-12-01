---
id: "FIX.465"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.465 — A fixed object (well, street-lamp, fireplace) is drawn twice, its model does nothing and it is offered as ground loot (FEAT.189 live fail)
## Goal and scope

FEAT.189 failed live at the Well #3890 (Fornost, mume:6856793): the well drawn twice (a 3D model and a small floor
picture); a click on the model did nothing; a click on the picture opened "On the ground: Stone well, Street-lamp"
with Grab all. Same cause showed the fireplace twice at the Crown of Arnor Inn (FIX.460). Evidence: storage-notes/live-checks-2026-11-12/ (arch, the ThinkPad live checks with Idwar on main 223cde48a)
18-well-click.png, 19-at-the-well.png, 20-stone-well-click.png, 21-well-model-click.png, 41-after-void-look.png.

Owned: src/runtime/session/fixed_objects.gd, src/runtime/features/fixture_ties.gd, tests/fixture_verbs_smoke.gd.

## Acceptance

- A line of the curated fixed list (data/items/room_objects.json) is never loot: no ground picture, no "On the
  ground" row, no Grab all, even where items.json lists its name.
- The well's model at #3890 opens the well's card with its verbs (drink, fill); the inert street-lamp and fireplace
  drop off the panel and the heap (FIX.349's rule).

## Validation

tests/fixture_verbs_smoke.gd (curated line beats items.json; a reading quoting words from within the line ties).
Live re-check: At the Well, click the well model (card, Drink/Fill), no floor picture, no Grab all; the inn's
fireplace drawn once.

## Decisions and evidence

- Cause 1: FixedObjects.is_fixed() checked "MMapper names a known item (data/items/items.json)" before the curated
  line list. items.json was filled from mumedb.org, which files fixtures as carried ("stone well", "street-lamp",
  "fireplace", 18 `line:` records too), so the well, lamp and fireplace counted as loot: heap picture, loot rows,
  and no FixtureTies tie (it ties fixed objects only).
- Cause 2: #3890's well prop has the evidence `reading: well "circular stone well" (...)` (data/overlays/props.json.gz),
  a quote from within the line; matching_prop() took a quote only when the line began with it.
- Decided by Fable, 2026-11-12: the curated line always wins over items.json (ordering, no noun heuristic); a clean-up
  of mumedb fixtures out of items.json is worth doing as data work but is not the fix.
- The model seen from Market Square (18) is not tied there by design: ties are made for the body's room on listing.
- Live re-check 2026-11-12 (arch `storage-notes/live-recheck-2026-11-12/`, 02, 03, 08): the well's card at #3890 shows
  Examine · Drink and no Fill. That is as designed: FixtureVerbs offers one "Fill <container>" per drink container
  carried (at most 3, sent as `pour <source> <container>`, FEAT.187's audit: filling water is `pour`), and none without
  one; Idwar carried no drink container then. No fix. Re-check Fill with a waterskin carried.
- Noted, no fix now: a second well model stands about one room north of #3890 and does nothing on a click
  (08-far-well-click.png): it belongs to another room, and ties are made for the body's room only (above).

## Handoff / resume

Updated: 2026-11-12 (ThinkPad liveworld worker)
Commit: fix/live-world-state-1112
Implemented: line check first; a quote within the line ties.
Next action: live re-check; consider the items.json clean-up.
Blockers / unverified: no live test.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> At the Well 3890 the well is still drawn twice: two separate well models stand in the room, one with a shingle roof north of the player and a plain one south of it (close, play-north).

Look at: 3890 close: the two well models

Pictures:
- <storage>/ticket-shots/2026-11-22-b3b/FIX.465/3890-play-north.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.465/3890-play-south.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.465/3890-overview.png
- <storage>/ticket-shots/2026-11-22-b3b/FIX.465/3890-close.png

Capture rooms: 3890

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the top-down view of the Fornost square shows a well model near the player and a second well-like model a few cells north; a still picture cannot show whether one is a duplicate floor picture, nor the click and ground-loot behaviour. Failed once before.

Look at: Live at Well 3890: is the well drawn once, does a click on the model act, and is the well (or street-lamp) no longer offered as ground loot with Grab all.

Pictures:
