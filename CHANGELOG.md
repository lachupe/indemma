# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-16 — Street flagstones are smaller relative to people and buildings, with proportionate joints, chips and depth.

## 2026-12-16 — Missing paving stones leave shallow pockets of grit and broken stone. Enhanced contact shadows give gates and scenery more depth in daylight.

## 2026-12-16 — The world bake now chooses positions for common props, including lamps, and keeps live edits responsive to changes in the room.

## 2026-12-16 — Town paving has straighter, uneven courses, worn joints and softer transitions into tracks. Wet stone and contact shading respond to the surface.

## 2026-12-15 — A wall or model refresh no longer throws away work on other nearby walls.

## 2026-12-15 — Miniature buildings now preload their exterior model before the queue places them.

## 2026-12-15 — The coordinator reports free space and expired graphics cache cleanup on the status board.

## 2026-12-15 — Check installed sounds, fallbacks and zone music and record the offline listening route with per-channel loudness.

## 2026-12-15 — Fine ground adds scanned soil, gravel and stone grain to nearby streets.

## 2026-12-15 — Drag the main view with the left mouse button and use Reset view to return. Find room artwork under the minimap and room mode in the gear.

## 2026-12-15 — Cache cleanup defers while a bake or landing package holds the bake lock, including during Python steps.

## 2026-12-15 — The Journal names acceptance decisions, team waits stay out of Issues and resumed sessions clear old blockers.

## 2026-12-15 — The board shows running and waiting jobs, slot availability and usage for four CLI profiles with separate worker and coordinator priorities.

## 2026-12-15 — A stale board tab can submit a decision after a restart without losing the note.

## 2026-12-15 — Bells keep their direction, closed doors quiet nearby rooms, and distance and echo follow the listener as you move or peek.

## 2026-12-15 — The Messages request checkbox sits beside its label, including on narrow phones.

## 2026-12-15 — Worker gates check direct dependencies and prop fit, leaving broader suites to landing and verification.

## 2026-12-15 — The bake plan lists five follow-ups for incremental calculation and export, with test cases and measurements.

## 2026-12-15 — The fast-loop test plan links the four follow-ups and the evidence each needs.

## 2026-12-15 — Sound tests now clean up listeners before their map windows and exercise mute with initialized audio buses.

## 2026-12-15 — Weather can use the installed fallback recording outdoors and through a roof.

## 2026-12-15 — Missing sounds free their slots. Audio commands explain unavailable tracks and allow four one-shots and four loops at once.

## 2026-12-15 — The Journal shows what landed, its effect, remaining work and a session-selected ticket picture.

## 2026-12-15 — Graphics offers an optional Atlas treatment for distant open-world terrain while keeping the landscape in 3D.

## 2026-12-15 — Graphics groups lighting and shadows, explains their costs and lets you switch contact shadows and surface reflections independently.

## 2026-12-15 — Ticket review rejects stale captures and changed requirements, tracks rework authors and respects wide retake requests.

## 2026-12-15 — Spell effects leave notifications clear and the normal mix returns immediately on disconnect.

## 2026-12-15 — Queue workers from Topics, manage parallelism and usage in Workers, and read progress in Journal.

## 2026-12-15 — A disposable agent trial tests 16 decisions about bake requirements, ownership, verification and recovery.

## 2026-12-15 — The status board and CLI show local Codex usage, coverage, ticket completions and rework.

## 2026-12-15 — The board follows up missed decisions and unfinished work, gathers paired worker and advisor reports, and holds disputed branches at handover.

## 2026-12-15 — Prioritize a topic or choose the next ticket, follow progress and withdraw open requests from Overview.

## 2026-12-15 — New tickets carry acceptance criteria, verification routes and independent reviews. The board reports provider limits when available.

## 2026-12-15 — Select a topic to see current work, dependencies, planned and reported hours, and a ticket timeline across the board.

## 2026-12-15 — Streaming checks now cover stale terrain and model choices during a turn.

## 2026-12-15 — Open coordinator run reports and timestamped activity from Landings, including results from detached jobs.

## 2026-12-15 — Acknowledge alerts or choose a session to clarify and close them from Issues and blockers.

## 2026-12-15 — The client learns which models are used often nearby and reads ahead along likely exits when play is quiet.

## 2026-12-15 — Nearby terrain updates can span frames, and neighbouring side tiles reuse model information.

## 2026-12-15 — Waiting scenery gets a turn while commands and incoming text keep priority.

## 2026-12-15 — A local room move with unchanged terrain can reuse the Land and World calculations.

## 2026-12-15 — A local room edit has less layout work and an unchanged output can now stop a change to the people calculation.

## 2026-12-15 — A local move in an independent portal frame now sends only the affected room views to the next bake step.

## 2026-12-15 — Room tiles follow room changes and update both the old and new tile when a room moves.

## 2026-12-15 — Static prop plans use the same positions and angles as rooms rebuilt during play.

## 2026-12-15 — Room tiles now carry pinned prop poses and approach and corner choices for lamps and other scenery.

## 2026-12-15 — Keep the original kit wall choices and mounting widths in the side index.

## 2026-12-15 — Load baked wall and tile information directly when entering the world.

## 2026-12-15 — Message rules can replace or silence tell sounds and play a notification once for an incoming line.

## 2026-12-15 — Current sessions show their agent and available model beside the session name.

## 2026-12-15 — The status board distinguishes active blockers from normal progress and offline laptops.

## 2026-12-15 — The status board separates current sessions from unconfirmed chats and shows idle sessions separately from working ones.

## 2026-12-15 — The status board no longer asks again about the five approved stage 2 steps.

## 2026-12-15 — The gate reports broken documentation paths before the bake.

## 2026-12-15 — The warm-read tests use local map inputs and avoid twenty redundant bakes.

## 2026-12-15 — Mine carts now fit the space reserved for them along the track.

## 2026-12-15 — Uncached Python checks no longer change nested runner behaviour.

## 2026-12-15 — Check the materials the game uses and retain clearance checks when prop models change.

## 2026-12-15 — Faster test selection and fewer duplicate and map-dependent checks, with a test inventory and clearer gate instructions.

## 2026-12-15 — Tells and critical alerts take priority over busy combat sounds. Muted effects and cancelled casts release their voices.

## 2026-12-15 — Incoming spells sound from the visible caster and land with a centred impact on the player.

## 2026-12-15 — New characters start with simple aliases and movable class buttons. Rebind command line shortcuts, mouse drags and zoom in Settings, and import your own shortcuts and buttons.

## 2026-12-15 — Status prioritizes sessions, topics, decisions and blockers, with persistent board service and bounded coordinator dispatch.

## 2026-12-15 — The network and console go first. Scenery loading slows during combat and recovers after activity clears.

## 2026-12-15 — Hover over FPS to see recent command, text and scenery delays. Local performance logs include combat signals and loading queues.

## 2026-12-15 — The README now covers installation and development requirements. The decision index separates proposals and archived rules, and session briefs follow replacements.

## 2026-12-15 — The status board now carries project notices and topic handovers. Start with tools/status.py brief to find the current handover or ticket.

## 2026-12-15 — Sessions can locate the assigned goal and original decisions with tools/status.py brief ID. The board distinguishes open and set-aside tickets and verification checks the landed work.

## 2026-12-15 — Scenery loads skip unused meshes and Fast rooms unpacks ground meshes in C++.

## 2026-12-15 — Trace the repeated room tile work to both ground and scenery requests.

## 2026-12-15 — Record tile decoding costs and a plan to avoid repeated mesh work.

## 2026-12-15 — Street lamps and other props can show their loaded models while nearby rooms are still being built.

## 2026-12-15 — Fixed incoming documents inheriting another reader tab’s expanded list.

## 2026-12-15 — Fixed missing window commands, late replies changing the wrong view, stale palette colours, dialog ordering, combat notices and compact profile layouts.

## 2026-12-15 — Fixed startup controls and overlapping dialogs, reader navigation and search, and replies changing recipient while typing.

## 2026-12-15 — Fixed a missing loading stand-in for horses used as room scenery.

## 2026-12-14 — The top of the burial mound west of the burial grounds now sits one cell west of the chamber below it.

## 2026-12-14 — Status board tracks now keep finished tickets in a Done / Archive folder and show refreshed track summaries.

## 2026-12-14 — FIX.1136's text names the X lock file without a machine path.

## 2026-12-14 — Two release-build faults found while building v0.2.2 are tracked (FIX.1135, FIX.1136).

## 2026-12-14 — The 0.2.2 update has its own What's new text in the launcher.

## 2026-12-14 — Replaced five more procedural props (bow rack, workshop tool rack, barracks wooden bunk, mine ore cart, fish-drying rack) with textured Meshy models.

## 2026-12-14 — The corner minimap now resizes freely into non-square proportions with a subtle hairline grip and displays a crisp circular Westmarch compass dial inside its upper-left corner.

## 2026-12-14 — Added half-timbered street gables, stone chimneys, wooden window shutters, coursed masonry/plaster/timber shader grain, multi-pane leaded casement windows, and round Hobbit windows to town houses and cottages.

## 2026-12-14 — Fixed orphan Button/Control cleanup when closing InventoryWindow or HUD pages.

## 2026-12-14 — Added touchpad gestures and Alt+Left orbit, Minimap context menu with Walk/Details/Copy #id and clickable Compass, 3D Fresnel hover glow with right/double-click #way door actions, Classical/Modern Room Info toggle with hold KP 5 peek, log links/collapse/context menu, and 22 curated room artworks with preview and lightbox.

## 2026-12-14 — Replaced procedural shop props (woven rug, produce crates, butcher block, bread oven) and Kenney market stall with textured Meshy models and added timber hitching rails outside inns and stables.

## 2026-12-14 — Town fountains now draw the weathered carved grey stone Meshy model instead of the untextured procedural fountain, and outdoor town streets and squares gain wall-base barrels, crates, benches and carts everywhere.

## 2026-12-13 — The Prancing Pony Inn and inhabited Meshy town buildings now glow warmly through their windows and dormers at dusk and night, and Mannish town buildings gain raised stone curbs, stone plinths and half-timbered overhanging upper storeys.

## 2026-12-13 — Buildings, roofs and props now show PBR roughness, specular and rain-wet sheen; town streets gain stone macro-variation, mortar moss, wall-base grime, feathered borders and reflective puddles; and Settings > Camera / #view oblique adds an Oblique 3/4 town camera framing preset.

## 2026-12-13 — Towns, Blue Mountains halls, caves and camps now cast warm amber street, lantern, torch, campfire and porch pools at dusk and underground on Enhanced Forward+, inhabited buildings glow with mullioned windows at night, and carried light sources emit HDR glow and tint the player light pool.

## 2026-12-13 — Graphics > Atmosphere (Enhanced) adds filmic AgX tone mapping, subtle HDR bloom, contact shadows, wet reflections, sky-tinted natural ambient and outdoor aerial depth haze on Balanced/Full presets while keeping Minimum/Laptop and Compatibility on Classic.

## 2026-12-13 — Board messages now wake a waiting session: `tools/status.py wait`, a Stop hook that will not end a turn with a message unread, and refused unknown receivers.

## 2026-12-13 — Things lying on a throne, in a rack or on any other fixture are listed under it and taken from it, and the loot dialog says why a take was not sent.

## 2026-12-13 — A deleted or changed native library descriptor no longer makes the baked room tiles read as stale, so rooms are not produced at run time after native library work.

## 2026-12-13 — The graphical Keymap overlay (Game › Keymap… or #window keymap) displays every bound keyboard, numpad and mouse input live with search, click-to-highlight and direct link to Client Settings.

## 2026-12-13 — Tickets: file FIX.1129, FIX.1130, and FIX.1131 from player intake.

## 2026-12-13 — A keymap overlay (Game > Keymap…, the ? key) draws the keyboard, number pad and mouse with what each key does, and a legend below.

## 2026-12-13 — The startup test plays an offline character again, so it checks the start and in-game windows instead of failing on an empty list

## 2026-12-13 — internal

## 2026-12-13 — internal

## 2026-12-13 — The login's "Use the terminal" now opens the command line with a way back to the form; "Remember me" is removed for now; nothing before the game reacts to right clicks; the start screen shows only Sound, Settings and Quit at the top.

## 2026-12-13 — The character select handles accounts of a hundred characters with search, side, race and class filters, sorting and pins, and a first login shows MUME's facts read only beside every Indemma choice.

## 2026-12-13 — A change to the UI theme no longer makes the baked room tiles read as stale, so rooms are no longer produced at run time after UI work.

## 2026-12-13 — New worktrees no longer stop on the retired gag native library

## 2026-12-13 — The status page's session output finds new sessions at once and keeps working while the board tab is closed

## 2026-12-13 — A fresh worktree no longer stops on a leftover libgag_index.so after the gag library was retired.

## 2026-12-13 — A call for rescue from your group shows a Rescue button on the quick bar, beside one for the member most hurt

## 2026-12-13 — Your Log rules (log-rules.json) are now #level lines in your Core file; the MMapper rule editor is gone from the Log menu, and Edit Line Fate… does the same job

## 2026-12-13 — The Log & Transcript settings hold one table of your gags, Log levels and marks with an On switch, Edit and Remove for each, and a Log line's menu has one Edit Line Fate… entry

## 2026-12-13 — Gags, Log levels and highlights now share one engine: #level and #mark join #gag, and the Log menu's Gag and Highlight open one Edit Line Fate dialog (your highlights.txt moved into #mark lines in your Core file, the old file kept as .bak)

## 2026-12-13 — Client Settings rework notes recorded on its tickets.

## 2026-12-13 — Client Settings opens from the capture tool and the menu under its new name.

## 2026-12-13 — Client Settings is one master-detail editor with six sub-tabs, a multi-line command editor with a live syntax check, and a Slots & Quick tab that replaces the skill picker popup.

## 2026-12-13 — Settings are now seven categories in three groups; Comfort lives under Gameplay & Discovery, keys and aliases under Client Settings.

## 2026-12-13 — The client ships a manual and a prompt that lets an AI convert a Powwow, TinTin++, Mudlet, JMC or zMUD setup into your rules files.

## 2026-12-13 — Aliases, keys and actions can be written over several lines in { } blocks, and saving from the editor keeps your comments.

## 2026-12-13 — Interface ships Spectral, Fira Sans, and JetBrains Mono, lifts Westmarch/Imladris/Gondor with distinct surface tiers, adds subtle character-aware Free Peoples and Dark Side engraved window ornaments (toggleable in Settings > Interface > Window ornaments), backs the top-right menu strip, fixes the Settings rail highlight, and expands the Settings workspace.

## 2026-12-13 — Double-click a room to walk there by the shortest way you know, stopping on a fight, a refusal, a movement key or Escape

## 2026-12-13 — Double-click a room to walk there step by step by the shortest way your character knows; a fight, a refusal, a step by hand or Escape stops the walk.

## 2026-12-13 — A change to a native C++ library no longer counts as bake code, so UI and engine-library work never needs a world bake.

## 2026-12-12 — The facts table lists the ticket priority and the page's priority requests

## 2026-12-12 — The status page keeps what you opened across refreshes, lets you set P0-P3 on any ticket row, and sends a quick message from each session card

## 2026-12-12 — The status page shows each session's live output in its own tab, with a message box and an Open in Claude link

## 2026-12-12 — Sessions hand ticket changes over at once and list a track's tickets in its goals row, so the status board shows them

## 2026-12-12 — On the status page, what you accept or answer leaves the open list at once and waits in a folded 'You decided' list until it closes

## 2026-12-12 — The status page shows a one-click #goto chip and the pictures for each ticket, tags sessions and senders laptop or arch, and hides sessions silent for over 36 hours

## 2026-12-12 — The status page fetches pictures from the test machine again, and its acceptance list matches what waits on you

## 2026-12-12 — The status page has tabs (tickets and machines first; acceptance, communication, landings, tracks and topics) and you can read and send board messages from it

## 2026-12-12 — The status page takes the user's acceptance: pictures to enlarge, Accept and Not yet, questions with You decide, Submit and let's talk; tools/status.py open starts it.

## 2026-12-12 — The 0.2.1 update has its own What's new text in the launcher

## 2026-12-12 — No more square grid in the grass of open fields.

## 2026-12-12 — Only the shipped default keys exist: the keys-classic and keys-f3-target layouts are no longer shipped

## 2026-12-12 — In third person the camera follows the mouse by default, also for installs that had saved the old default

## 2026-12-12 — The character setup page names its choices plainly: aliases and bindings imported from built-in templates, the default keys, Discovery options in words

## 2026-12-12 — Character creation: the body is chosen with the portrait; the portrait arrows change the body, and only bodies of the chosen race are offered

## 2026-12-12 — Clicking a figure while looking around or fighting no longer opens its examine card and frees the pointer

## 2026-12-12 — Rooms a hand placed inside an instance keep the hand's size and spot; neighbours no longer grow into them

## 2026-12-12 — Split plain water shaders to eliminate full-screen copies on Plain water and Compatibility, and trimmed redundant water, rock/roof detail, mountain noise, and road texture ALU.

## 2026-12-12 — Batched console transcript renders and scrollback trims, unblocked file reads from unrelated background I/O writes, moved command history serialization off the Enter send path, and removed the dead per-frame status string loop.

## 2026-12-12 — Fixed Compatibility double-darkening in cover clutter, cave formations and stone roads by routing all shaders through colour_space.gdshaderinc.

## 2026-12-12 — The 0.2.0 release notes add what pkg28 and pkg29 brought: place sounds, notices, offline characters, real models first and the east temple.

## 2026-12-12 — A cave mouth above a valley's river stands on its path with a foot of rock, no longer hanging over the valley

## 2026-12-12 — The lid over a way down lies on sloping land along its whole edge, never standing over it downhill

## 2026-12-12 — way_placement_smoke checks the way rules (linked ends at one point, stacked ways up, plate openings clear of standing spots) instead of one bake's rooms

## 2026-12-12 — A way over the ground now points at the room it leads to where the two rooms' land plates are centred off their line.
