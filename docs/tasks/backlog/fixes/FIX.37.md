---
id: "FIX.37"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.37"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2756-2779"
closed: "2026-11-02"
---

# FIX.37 A guildmaster in the room list but not drawn

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2756 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2756–2779

- **FIX.37 A guildmaster in the room list but not drawn** (F H · U H · I M · C S) *the user, live test 2026-10-03*:
  in Fornost's Ranger's Guild (mume 1378749) "A ranger stands quietly here, willing to teach his knowledge of
  woodcraft." shows in the room panel, but no figure stands in the room. The second run's capture
  (all-2026-10-03-134913.log:464-500) has Room.Info, Room.Chars.Set (beagle id 4, ranger id 3) and Map.Position
  all for that room: the data side followed the player in every room of that run, so the cause is the client's
  figure. (An earlier reading here, "the position stayed in Guild Street", was wrong: the terminal in the user's
  screenshots was scrolled up.) **Not reproduced 2026-10-03** (CHANGELOG): the capture's packages replayed headless
  on adra.xml, plain and with the user's own Discovery knowledge, draw the ranger visible and upright at the guild's
  west end (the guildmaster's spot, 1.6 from the wall) and the beagle beside him; tests/guild_keeper_drawn_smoke.gd
  (map tier) keeps it so. **The user, 2026-10-03: "Inside the guild"** -- character and camera were inside the
  Ranger's Guild. Still open. The replay used the profile's knowledge saved after the run, where the guild was
  already discovered; live, 13:50:56 was the guild's first visit, so Discovery mode had to add it to the Fornost
  Erain already built (57 rooms) while Room.Chars.Set came in the same moment. Lead: occupants placed into a room
  that a discovery rebuild then replaces, or placed before the room exists.
  **Fixed 2026-10-03** (CHANGELOG, landed 8fe8c3a9): going into the eyes inside the guild left a keeper on a role's
  spot at the west wall, out of the eyes' sight (RoomOccupants.set_spots()). **Ruled out 2026-10-04** (CHANGELOG): the
  first-visit lead (the knowledge saved at 13:59 has the guild found on 2026-09-27, visits 3; the replay with the guild
  taken out of it discovers it and draws both figures); entering already in the eyes; Room.Info, Room.Chars.Set,
  Map.Position and Room.Contents in one frame; the figures' meshes on layers the camera skips, outside a visibility
  range, or drawn as a shadow alone (guild_keeper_drawn_smoke checks the last three now). Left: what the renderer
  does (the live game ran Forward Mobile on the iGPU) is not seen headless; the user's next visit to the guild tells.
  **Checked 2026-10-08:** the fix is on main (4cb307eb, landed 8fe8c3a9); tests/guild_keeper_drawn_smoke.gd green on
  a3d74a58 (map tier by default: it has no line in tests/tiers.txt). Open only as the user's next visit to a guild
  (*live*).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
