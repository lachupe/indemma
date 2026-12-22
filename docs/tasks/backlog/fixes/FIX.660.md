---
id: "FIX.660"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.660 — Farthing Lane hand instance (s1125t) names a space the rules no longer find: ignored, its rooms not in it
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-11-26 (Europe/Berlin)
Commit: on fix/batch-b (see the branch's FIX.660 commit)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: cause: the hand entry `space:farthing-lane` (77926dc66, s1125t) listed its rooms as `members`, the rules'
internal word (found.json / SpaceRules), not `rooms`, the hand's (SpaceSchema.hand_picks_rooms()). With no `rooms` nor
`rule` the load read it as asking for a rules' space by that id, which found.json does not hold (unheld_entries()), and
ignored it; its rooms and keys were fine (all 10 rooms in the 2026-11-25 map, front mume:4824327 = 2423). No rekey issue.
Fix at the source: OverlaySchema.space_error() refuses `members` on any space entry not turned down (a layer saying it
does not load; `members` stays for a rejection's turned-down rooms, SpaceRules.listed_apart_rooms()); the entry now says
`rooms` (+ `origin: hand`). New SpaceRulesLoad.unbound_entries(): hand entries binding no room (unheld, or own `rooms`
the map lacks); tools/place_by_hand_probe.gd emits it as `unbound`, tools/place_by_hand.py check prints UNBOUND and
exits 1; tests/hand_lines_fresh_smoke.gd (map tier) holds it at 0; tests/test_hand_spaces_bound.py (fast, offline)
checks every shipped layer's entries name `rooms`/`rule` or a found.json space, and no `members` outside a rejection;
tests/found_stale_smoke.gd covers unbound_entries() and the schema rule. Intake checklist: docs/manual/store-and-machine.md
"A new MMapper map". No other shipped hand entry is unbound on main (0 UNBOUND, 0 unheld).
Validation: place_by_hand.py check (watch 2423, 123196, 123197, 123205) on the 2026-11-25 map: rooms 123196.. are in
space:farthing-lane (portal at 2423 west), 0 UNBOUND, no unheld/no-rooms warning (its exit 1 is only the instance front's
two "do not meet" lines, as every instance front). found run: exit 0, no farthing-lane warning (found.json's header
refresh it wrote was reverted). found_stale_smoke ok (42), hand_lines_fresh_smoke ok, test_hand_spaces_bound ok (fails
on the old layer). No pictures (needs the bake); no gate (coordinator's batch).
Next action: land in the batch (bake stale from `read`: layout_hand.json and space code); pictures 2423 looking west and 123196.
Blockers / unverified: the drawn instance is unverified until the landing's pictures. Unrelated: found run prints "Parse JSON failed" in written_layers() (found_tool.gd:255) reading a gzipped layer as text (props.json.gz), pre-existing.

## Goal and scope

Found by the coordinator, 2026-11-26, during package s1126a: `found run` on main and `place_by_hand.py check` both warn
"hand space entry names a space the rules no longer find, and is ignored: space:farthing-lane" and "Space
space:farthing-lane has no rooms in this map". Farthing Lane was laid by hand as its own instance from Hobbiton Village
(2423) west (the user, 2026-11-25; mapedit/farthing-lane-instance, landed in s1125t). So the instance the user asked for
is probably not drawn: its rooms fall back to whatever the rules give them.

Find why the hand entry does not bind (its room keys after the new map's rekey? the entry pointing at a rule space id
that the rules no longer form?) and fix it at the source, so a hand instance of new rooms binds by its rooms, not by a
rule space's name. Add the check to the new-map intake checklist.

## Acceptance

- `found run` and `place_by_hand.py check` print no warning for space:farthing-lane.
- From Hobbiton Village 2423 west the player enters the Farthing Lane instance; its rooms are drawn inside it.
- A hand space entry that binds to no rooms fails a check (not only a warning).

## Validation

Pictures after the bake: 2423 (play, looking west), the first Farthing Lane room.
