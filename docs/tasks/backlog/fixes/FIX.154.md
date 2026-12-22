---
id: "FIX.154"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.154"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.154 — readings_places_smoke red on main: 11 rooms the layer gives a masonry are roofed, not under the ground

## Goal and scope

Split out of FIX.148 (2026-10-14, branch `opencode/fix-148`), which triaged the seven map-tier tests red on
main. Observed on main (765712b1), `--map=/home/db/mume/adra.xml`:

```
FAILED: Every room the layer gives a masonry stands under the ground (11 do not: fp:a34275cbdcc5 The Noble Room (17840): roofed; fp:b72a39a15bc1 A Warg Pen (104292): roofed; fp:e1093a36545b The Noble Room (17841): roofed; mume:13532856 End of a Corridor (596): roofed; mume:14337055 The Kitchen (15004): open; mume:1473266 Underwater Channel (18779): open; mume:16433962 Dark Pit (2157): roofed; mume:16591441 Small Nook (6092): roofed)
Readings places smoke: 1657 rooms, { "sky": 193, "masonry": 1448, "natural": 219, "worked": 77, "hewn": 1152 }
```

Eight of the eleven rooms are named in the message; the layer gives them a masonry place reading while the
sky rule roofs them (or, for two, opens them). Give the case its verdict, as FIX.132 did for
pandora_areas_smoke: a regression in the place/sky rules, or an expectation a deliberate landing superseded,
citing the commit that changed the result.

## Acceptance

- The smoke green on main, or the check updated to what the game counts today with the superseding commit
  cited; no assertion weakened without that cite.
- If the masonry and the sky genuinely disagree for a place, the rule that makes them agree is fixed and a
  focused regression stays behind.

## Validation

`./run.sh --headless --script tests/readings_places_smoke.gd -- --map=/home/db/mume/adra.xml`; the worker gate
is `tools/quick_gate.sh readings_places_smoke` at handoff. Python companion: tests/test_readings_places.py.

## Decisions and evidence

Verdict pending: the place reading's batch (Y.4, cce3b8dba) and the skies' (Y.8, 4c295b04c) are the two
sides the check holds together; bisect each named room's sky and masonry to the landing that moved it
(`git log -S` on the room ids, then a run on the commit and its parent, as FIX.132 and FIX.148 did).

**Verdict (2026-10-14, mume-da/reds-ground): ten of the eleven a stale expectation, one a data fix.**

- Ten rooms (The Noble Room 17840 and 17841, End of a Corridor 596, The Kitchen 15004, Underwater Channel 18779, Dark
  Pit 2157, Small Nook 6092 and the three unnamed in the message) are batch P3b-look lines: `8788bee03` (Wire what's
  read, package 3b: the look-only sky, the user 2026-10-10: "Look-only sky") gave them `look_sky: underground` with
  their masonry and left their `sky` as the rule has it, on purpose, since their sky took rooms out of a hand or
  Pandora frame. The look's readers ask RoomSky.look_sky_of(); the check asked sky_of(). The masonry is a matter of the
  look, so the check now asks look_sky_of() (the room's own sky named beside it where they differ). Superseded by
  8788bee03; no check weakened: every masonry room still must be drawn under rock.
- A Warg Pen (104292, fp:b72a39a15bc1) is a P3-moves masonry line (`5e6241b2b`, hewn: "in a room so low") and has no
  look_sky: INDOORS with its one way into A Kennel (TUNNEL) behind a cage door, in A Twisting Tunnel (cave:mume:16490480,
  49 of its 50 rooms underground), the sky rule roofs it as a building (built_indoor() comes before sealed_by_rock()),
  the case 59474e36e settled by hand for Moria. Fixed by a hand entry in data/overlays/readings.json, `look_sky:
  underground` (the look alone, so no space, frame or found.json entry moves; a `sky` entry would change found.json's
  skies, which only its writer refreshes).

Closed 2026-10-25 by test: readings_places_smoke (every room the layer gives a masonry stands under the ground, read by look_sky_of()), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 2b6ae1dee on mume-da/reds-ground (tests/readings_places_smoke.gd, data/overlays/readings.json)
Implemented: the masonry check reads the drawn sky (look_sky_of(), 8788bee03); A Warg Pen's hand look_sky.
Validation: readings_places_smoke red before (11 do not), green after (rc 0, "Readings places smoke: ok", adra.xml);
python3 -m unittest tests/test_readings_places.py, test_readings_skies, test_readings_sides, test_readings_water,
test_readings_props: OK.
Next action: look at A Warg Pen (104292) in A Twisting Tunnel: drawn under rock now (dark of rock, no roof).
Blockers / unverified: nothing rendered; whether a `sky: underground` hand entry (with a found.json refresh by its
writer) should replace the look-only one is the coordinator's to say.
