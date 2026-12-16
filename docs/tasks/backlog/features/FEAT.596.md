---
id: "FEAT.596"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "e8c86636d2e1 2026-12-13"
asked_user: "2026-12-16 e8c86636d2e1 2c2b6705cfd540e1 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/ux-track3b-highview-walk"
---

# FEAT.596 — High View: double-click a room to walk there by a discovery-safe path
## Goal and scope

Neon's UX/UI plan of 2026-12-12, Track 3.4 (`<storage>/ux-ui-2026-12-12/ux-ui-master-spec-and-plan.md`; the user gave
Tracks 3b, 4 and 5a to the test machine's worker, "agree with Neon"):

> **High-View Double-Click Room to Walk:** In High View, double-clicking a visible room computes a **Discovery-safe**
> shortest path (`DiscoveryPolicy` — never routing through unknown/unrevealed secret exits!) and walks room-by-room
> through the existing `ActionModel` / `MumeLink` path runner. Cancels immediately on combat (`fighting`), refusal
> (`MMapper.Char.Refused`), closed/locked door, or any manual movement key / `Escape`.
> Verification: "Smoke test: double-click walks 3 rooms, stops on combat/refusal/Escape, and refuses hidden exits."

(Neon's notes proposed the id FEAT.599; task_index reserved FEAT.596.)

Fact and owner: new `route.known_walk`, owner `src/runtime/map/known_route.gd:walk`.

## Acceptance

- `Double Left on room=#travel $room` (data/config/system/keys.txt, rebindable like the other clicks).
- The path is `KnownRoute.walk()`: rooms entered and ways known only (DiscoveryPolicy through `known_targets()` /
  `mapped()`), never into or through a deathtrap, never by an exit with several rooms.
- One step is sent at a time, the next once MMapper puts the body in the room before (`RouteWalk`, `Navigator.route_arrived()`).
- It stops on a fight (`ActionFacts.fighting` YES), any `MMapper.Char.Refused` but a `queued` one (a closed or locked
  door is MUME's refusal), a step by hand (key or typed), Escape, or arriving anywhere else; the reason is flashed.

## Validation

- `tests/known_route_smoke.gd` (fast): no way through a secret not found or a deathtrap; a found secret is a way; only
  rooms entered; Discovery off knows every secret; RouteWalk's going / away / arrived / stop.
- `tests/free_travel_smoke.gd` (map tier): `#travel` to a room three steps away sends one step per arrival; a refusal,
  Escape, a fight and a step by hand stop it.

## Decisions and evidence

- No path runner existed: MoveQueue only remembers moves sent. The corpse's way back (G.14, `CorpseRoute`) was the one
  shortest-known-walk finder; it became `KnownRoute` (one API) and learnt to keep out of deathtraps.
- Works in every view where a room is clicked, not only the high view: the binding is an ordinary one. Open question below.
- Offline (free travel) the same runner steps the explorer, room by room.

## Open questions (the user's / Neon's)

1. Only in the high view, or in every view (recommended: every view; the binding is ordinary and a player can unbind it;
   first person rarely double-clicks a room)?
2. Show the planned route on the map while walking (not in Neon's spec; recommended: later, a separate ticket)?

## Handoff / resume

Updated: 2026-12-12
Commit: see branch feat/ux-track3b-highview-walk
Implemented: KnownRoute (renamed from CorpseRoute, deathtraps kept out), RouteWalk, Navigator travel/stop, #travel, binding, stops wired.
Validation: see the hand-over.
Next action: quick_gate once the machine is free, then PLEASE LAND.
Blockers / unverified: no live test with a character; no capture.
