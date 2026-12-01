---
id: "FIX.138"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.138"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1320-1322"
stage: "shots"
stage_note: "landed on main: 34065f6c0 (2026-10-13) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.138 Corpses must appear at the deceased figure's position

## Current triage

Fixed 2026-10-13 on `opencode/fix-138` (branch head after the landing commit below): a corpse is
MUME's *object* in the room from "R.I.P." on, not its character, so the corpse drawn from
`MMapper.Room.Contents` used to be given one of the room's own loot slots -- a wall place ahead of
the player -- while the figure's body lay where it fell, faded and went. The corpse now lies where
the figure fell, and the words over it say whose it is.

**What MMapper gives (read from the sibling repo, not guessed).**
`MMapper.Room.Contents` lists a corpse as any other object: `index`, `count`, `line`,
`keyword: "corpse"`, `target: "corpse"`/`"2.corpse"`, `container: true`, `state` -- and `name: null`,
since `name` is only the text of an `<object>` element inside the line and the spec says "whether
current MUME does so in a room display is not known" (MMapper's `RoomContentsTracker::build()`,
src/parser/RoomContents.cpp; the contract at
docs/specs/mmapper_frontend_protocol_spec.md). So the only thing that names the corpse is MUME's own
line: `"The corpse of a rooster is lying here."` (as in the live log of 2026-10-03). There is no
structured name to match on, and no death package links a corpse line to a figure.

**Naming: it already worked, where the client names a corpse today.** The room panel
(`GroundItems.shown_name()`), the room menu's heading and the thing card all name a container by
MMapper's line, so a corpse has always read "The corpse of a rooster is lying here". What was
missing was any name where the corpse itself lies: the stand-in drawn for it carried no label at
all. It now carries "corpse of <name>", spelled with the name the figure's own nameplate carried
(`RoomChars.plate_title`), since reading "a rooster" out of MUME's sentence is parsing that belongs
in MMapper. If MMapper ever publishes a corpse's name as a field, the label should use it verbatim.

**Matching.** The client keeps where each figure that died in the room fell
(`RoomOccupants.note_corpse()`, from `mark_dead()`, from the dead figure's Remove and from
`die_leaving()` -- the FIX.28 path that pins a death on a figure just taken out of the room), and
the container view asks it for the corpse whose line names that figure, by the figure's name being a
whole word of the line (`word_in()`). No MUME sentence is parsed. The place is remembered by
room/index/line so the corpse does not move when the room is laid out afresh or the body goes.

Evidence: ["TODO.md:1320 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1320–1322

- **FIX.138 Corpses must appear at the deceased figure's position** *user report, live play, 2026-10-11*.
  When a mob or player dies, place the newly appearing corpse exactly where that figure stood. Label it
  "corpse of <name>"; first check whether this naming already works.

## Handoff / resume

Updated: 2026-10-13 (UTC)
Commit: see `git log -1 opencode/fix-138` for the landing commit; worktree `/home/db/mume/indemma-fix138`.
Owned paths: `src/runtime/features/container_view.gd`, `src/runtime/world/room_occupants.gd`,
`src/runtime/world/room_occupants_departure.gd`, `src/runtime/world/combat_states.gd`, `src/runtime/features/contexts.gd`,
`src/runtime/app/navigator.gd`, `src/runtime/app/map_explorer.gd`, `tests/containers_smoke.gd`.
Implemented:
- `RoomOccupants` keeps where the figures that died in this room fell (`note_corpse()`), answers
  which corpse a MUME line is about (`corpse_of()`), and forgets them as the body moves to another
  room (`forget_corpses()`, called from `Navigator.place_people()`); `rebuild()` drops them too.
- The player's own death notes the player's corpse (`note_own_corpse()`, from `CombatStates.on_death()`),
  since the player is not one of the room's figures.
- `ContainerView` places a listed corpse at that place, lying the way it fell, keeps nobody else
  off it, and puts "corpse of <name>" over it (`words_over()`); the place is remembered per
  room/index/line (`_corpse_at`) so it survives the body's leaving and a re-layout of the room.
  A corpse is not matched to a prop of the room's words and takes no loot slot.
- `Contexts.SessionContext.occupants` (typed member, per docs/architecture-plan.md §1 rule 3) gives
  the container view the room's figures; the explorer sets it in `_ready()`.
Validation: `tests/containers_smoke.gd` (map tier, adra.xml) extended with `fallen_checks()`: a
rooster dies in the body's room, the corpse MUME then lists is drawn at the place the rooster stood
(checked under 0.05 units) and labelled "corpse of Rooster"; with the matching disabled the same
checks fail 2.16 units away and unlabelled. 126 checks green with
`/home/db/mume/adra.xml`. `tools/quick_gate.sh containers_smoke --map=/home/db/mume/adra.xml`:
PASSED, 4 of 4 (scripts_compile_smoke, architecture_smoke, overlay_source_smoke,
containers_smoke), logs in the folder the gate's last line names. Also run green:
combat_smoke (581 checks, no map), demo_studio_smoke, group_figures_smoke, mob_gatherer_smoke,
hover_card_smoke, architecture_smoke. Pre-existing red on this tree, unrelated and unchanged
(verified by re-running on the pristine tree): rooster_death_smoke (its "rooster" resolves to
`assets/creatures/tripo/Swan_Tripo.glb` through data/mobs/zone_models.json, so it has a death clip
and fails its own no-clip premise) and thing_card_smoke (screen-rect checks).
Next action: live verification by the user -- kill a mob in play and watch the corpse lie where it
fell and read "corpse of <name>"; then land (only the integrator pushes main).
Blockers / unverified: live play not done here; a headless pass is not visual acceptance. The
player's own death path (note_own_corpse) is exercised only by code reading, not by a check. A
second corpse of the same name in one room is matched in MUME's listing order, which is the best
MMapper's line-only list allows. A corpse in a room whose saved contents already hold that same
corpse line is drawn twice: once as the room's words' own prop, once where the figure fell.
Proposed TODO / changelog text: "FIX.138: a corpse now lies where its figure fell and says whose it
is -- the corpse MUME lists after a death takes the dead figure's place in the room, with 'corpse of
<name>' over it, instead of a loot slot of the room's own. Remaining check: live play."

### 2026-10-14: user report, follow-up FIX.187

The user's live play (badger on Road to Fornost 116640): the corpse vanished after the kill and came back on
re-entry. Cause found from the capture: no `MMapper.Room.Contents` follows a kill, and the fallen figure only lingers
1.8 s + 0.6 s fade, so nothing is drawn until the next room listing. Filed as FIX.187; this record's "lies where it
fell" path itself matched the death correctly.
