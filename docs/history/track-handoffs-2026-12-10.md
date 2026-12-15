# Tools and UX handoffs, 10 December 2026

Historical evidence only. The proposed grouping below was accepted on 10 December.
Use [goals](../plan/goals.md) and the board for current work and permissions.

## Tools track (hand-over of the Tools session, 2026-12-10)

The user, 2026-12-10: "i got to reduce the amount of sessions and set back to opus. Write your handover to the goals i
guess. As your track update". The Tools session (also "Release train" on the test machine) ends here; whoever takes a
row below starts from this section, the tickets it names and `tools/status.py notes tools`.

| Part | State on main (measured 2026-12-10, main 7617d5bd21) | Next, in order | Tickets |
|---|---|---|---|
| **Status board** (the user, 2026-12-09: "I keep bugging coordinator, single sessions, everyone around with one and the same question - Where are we at?") | Built and in use on the test machine: the state store (private repository indemma-status beside the checkout), events written by the gate, the hand-over check, the stage command, the queue and the landings; `tools/status.py board, lost, say, inbox, ack, note, notes, page`; three session hooks in the settings of the folder the sessions start in; the page (machines with load, memory, disk, Godot slots and what occupies them; what waits on the user; tickets by phase; tracks and topics that open into tickets; the landing glass; sessions; landings with changelog lines; a Refresh button, a 15-second reload, an alert when commands wait while slots are free). The page runs as the job `status-page` on 127.0.0.1:8583 from the main checkout and does not restart by itself after a reboot | 1. the user's answer on the topic list (below), then topics as records and a topic field on every open ticket, goals and roadmap generated; 2. the live fields out of the ticket records; 3. messages on the page and a waker for idle sessions; 4. the page's buttons (answer a question, ack, land, clean up); 5. a host that is not the test machine alone, then phone access (the user: ssh with a key from an Android phone, Termux; they still send the public key); 6. the skill. Not confirmed: the edit machine's setup (steps are in the channel), which sessions ran `hello` | FEAT.583 (manual: docs/manual/status-board.md, ADR 0306) |
| **Landing and slot tools** (goal 4's landing side; the user: "Every step is SINGLE, every step is RESUMABLE", "This is a MUST") | Landed 2026-12-10: a waiter that fits starts past one the memory rule refuses (FEAT.591 slice 1). Read, not built: how a package resume replays its steps (tools/land_package.sh, tools/land.sh) | No landing-tool change while a package runs. Then: 1. PERF.82 (a landing imports only when needed; a text-only landing waits for no slot) as PERF.80's first slice; 2. PERF.80 (each package step records what it ran on; a resume skips what its fix did not touch; the full gate once per package tree; proof: a dry package with a planted red); 3. FIX.1038 (a red main shares does not block a branch's gate; named tests run alone), handed over as docs/gate-shared-red-ticket; 4. FIX.1037 (a slot-taking run wrapped in a slot stalls the queue; leftovers of ended processes); 5. FEAT.591's lanes, after the user decides the lanes and their sizes | PERF.80, PERF.82, FIX.1037, FIX.1038, FEAT.591 |
| **Readings (gr-1)** | The group reading and its use in the reading layers and props are on main (FEAT.225, FEAT.531, FEAT.563 slice 1). The group sound points belong to the Spells and sounds session since 2026-12-09 (the user: "Hand this dats and wish to sound session") | FEAT.582 in a session of its own: prop shopping list, curator cards, 33 height cases, and the Emyn canyons under the forest floor where the descriptions say where they run (the user's answer is in the ticket) | FEAT.582 |
| **Release track** (goal 3's row holds the state) | Five release tickets closed on 2026-12-09 | the user's word on FIX.760 (the launcher's self-update on a real Windows machine) and FEAT.238 (the font look); the macOS install check on CI | FIX.760, FEAT.238 |

Waiting on the user from this track: the topic list; the lanes of FEAT.591; FIX.760; FEAT.238; the phone's public key; 25
tickets for a look and 15 blocked on a decision (the page's "Waits on you"). The user's answers of 2026-12-09 that other
sessions must act on: FEAT.434 (the list is called Inventory, no one-at-a-time layout, a waiting action never blocks the
game and Escape cancels it, hit points to the bottom of the sheet) and FIX.934 (a rule-chosen house model that does not
fit is not put).

The topic list proposed to the user on 2026-12-09, not yet answered: Caves takes in "Cave slopes as ways" and "Cave
variety and roughness"; "Models" becomes "Landmarks and special places" and takes in "Cities as icons"; "Exits and
secrets" takes in "Doors"; Houses takes in "Storey height by culture"; "Terrain and land" takes in "Land textures"; "Old
kits" becomes one cleanup ticket under the release track. Stabilize stays a track that every fix and map edit belongs to
unless a topic claims it.

## UX/UI track (hand-over of the UX/UI session, 2026-12-10)

The user, 2026-12-10: "write a topic handover or update in the goals file and we will archive this session" and "We have
the goals file in the repo, append the state of the track in that file". The UX/UI session ends here; whoever takes a row
below starts from this section and the tickets it names (FEAT.492's Handoff above all).

| Part | State (measured 2026-12-10, main 1cf23394fd) | Next, in order | Tickets |
|---|---|---|---|
| **Start screens and profiles** (the user, 2026-12-09: "There is one name - mume name."; "Mume character should be linked with profile. Mume characters data should be base for the profile") | Not on main: in the night's package (pkg15bake) as branch feat/guide-words with its two follow-ups (fix/wide14-inventory-capture, fix/profile-facts-rows). One name and no Role column; the start-up details on top at the right; the guide's dots go back; a MUME login always plays a profile made from MUME's race, side, class and sex (MUME's Char.StatusVars sends `sex` since 2026-12-09). Tests green alone; never tried against live MUME | after LANDED: one login with Idwar to prove the profile rule (the user, 2026-12-10: "Login idwar now, if you need"; tell them right before and after); then remove the worktrees and branches. The details' checks sit in startup_monitor_smoke, red on main for another reason (Bug Fixes has it) | FIX.1012, FIX.1013, FIX.1014, FIX.1015, ADR 0307, ADR 0309 |
| **The guide** (the user, 2026-12-09: "I'd like to see the new pages, with new pictures") | Not on main: the same package. 29 pages rewritten after the user's review, every page with a picture; the room card no longer lists a mount another rides. Three pictures are drawn diagrams and three pages keep old screenshots | follow-up pictures from the laptop's ten staged captures (`<storage>/shots/guide585/`, drawn with `<storage>/guide-585/render4.py`; `tools/guide_capture.gd` stages the scenes, screenshots by SHOT ORDER to the laptop); the shop page waits for a filled Shop window; two key lines change with Builtin Client's FIX.1017 | FEAT.585, FIX.1016 |
| **Palettes** | On main since 2026-12-09: three palettes with cards in the guide and in Settings | the user has not looked in the game; noted, no ticket: the cards in Settings are small and "Reset palette" stands oddly | FEAT.493 |
| **Group manager** (the user, 2026-12-09: "up to 4 more people in a very small version and the rest may be as simple minimal 3 lines hp, mana, moves"; "new member HAVE to be enabled to appear on the screen"; "Not only on the screen, on minimap, on main view etc") | Branch feat/group-view-492 (not handed over): `GroupView`, the one owner of how a member is shown, with its rule test green; nothing drawn from it yet. MUME shares group data automatically: nothing to enable | as ONE branch: the frames draw from GroupView (today's cards across the top and the roster go), the minimap and main-view marks follow it, the Group window, registry row and ADR | FEAT.492 |
| **News reader; player-made HUD values** (the user, 2026-12-09: "Reader of the news posts?", "blinded mobs counter?") | Tickets only | the user's word on the places (two more `#show` zones, a row of gauges) before any build; the command side is Builtin Client's | FEAT.589, FEAT.590 |

Waiting on the user from this track: nothing but the look at the guide's pages and the palettes once they are in the
game.
