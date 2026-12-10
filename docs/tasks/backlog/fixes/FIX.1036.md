---
id: "FIX.1036"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "304d37a64a5a 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1036 — door_ways_down_smoke: 12926's hidden way down is checked with discovery off, where the game knows every secret
## Goal and scope

tests/door_ways_down_smoke.gd is red on main at room 12926 (Haudh-en-Morgwaith): "hidden way down shows its cover and no leaf until
found", "has its WayCover", "shows nothing but its cover until found". The test never turned discovery on. Until ac44eca896
(2026-12-09, "the face's secret is the bake's one answer, DiscoveryPolicy the game's") RoomExits.hidden_hatch() asked the baked
secret and the raw find, whatever the discovery setting; since then it asks DiscoveryPolicy.way_unknown(), which with
discovery off knows every secret (secret_known(): `not enabled or way_found`), as a side's door already did (row_known()). So
with discovery off the game shows the way whole, by its one rule, and the test's own condition (the map's secret flag and no
find) no longer matches what the game asks.

Fact and owner: the game's answer "is this secret way unknown" is DiscoveryPolicy.way_unknown() (src/runtime/profile/discovery_policy.gd); the baked secret is exit_doors of edges.json.gz (12926:down secret true on today's world).

## Acceptance

- door_ways_down_smoke is green; with discovery on, 12926's way down shows its cover and no piece, throat, ring or arrow until found, and whole once found.

## Validation

door_ways_down_smoke by name (map tier).

## Decisions and evidence

- 2026-12-09 Diagnosis (after-bake worker): class C, a stale test, runtime side, no bake. Evidence: src/runtime/profile/discovery_policy.gd:143-152 (secret_known, way_unknown), src/runtime/rooms/room_exits.gd:355-360 (hidden_hatch); the diff of ac44eca896 on those two files; data/world/edges.json.gz exit_doors `12926:down` secret true; log `<storage>/tmp/bm-dwd-1209/door_ways_down_smoke.log`.
- Done on fix/after-bake-faults: the test turns discovery on for the room, asks the game's own way_unknown() and checks it agrees with the map's secret flag.
- Not a player-facing leak with discovery on. With discovery off every secret is shown, sides and hatches alike: whether a hatch should stay covered with discovery off (the behaviour before ac44eca896) is a call for whoever owns the setting; not changed here.

- 2026-12-10, branch fix/hatch-cover (Bug Fixes): the after-bake gate of pkg15bake showed the real fault. With discovery on, DiscoveryPolicy.exits() drops an unfound secret exit from catalogue.exits_of(), and KnownExits.shown() left it out of the room's vertical ways, so RoomExits.hidden_hatch()'s cover never ran: the hatch was not drawn at all, and the find handler crashed on view.room_build (cleared after the build). Fixed: KnownExits.covered()/drawn()/entry(): an unknown way the bake records as a secret door is drawn, covered (its entry read unfiltered, no marker or label until found); build_vertical_door(), cover_until_found(), lid_material(), hidden_hatch() take the catalogue from their caller. The test reads the map's secret flag from the room's own exits. The discovery-off question (a hatch shown whole with discovery off) is unchanged and still the user's.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: fix/after-bake-faults
Implemented: the test's condition
Validation: NOT run green yet: the first try died on a script error (the room had no view with discovery on and the room unvisited); the test now visits the room first, unrun because map-tier runs were paused for the package gate
Next action: none unless the discovery-off behaviour is to change
Blockers / unverified: none
