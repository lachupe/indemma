# Architecture Decision Records

Search this index by topic or number. Read the decision and any later amendments before changing a rule.
See the [standing summary](../decisions/current-project-decisions.md), [proposals](#proposals)
and [archive of superseded decisions](archive/README.md). Age alone does not retire a decision.

## How to add an ADR

1. Reserve a number with `python3 tools/adr_index.py reserve "Title"`. Copy the [template](TEMPLATE.md)
   to the returned path. The shared counter reserves the number across machines and branches.
2. State the decision, scope, reason and consequences. Cite the ticket and date. Keep any necessary
   excerpt exact and short. Leave out personal details, prompts and conversational exchanges.
3. Preserve accepted decisions. For a partial change, mark the affected clause and successor in the
   record and index. For a full replacement, move the old record to [the archive](archive/README.md),
   update links and replacement chains, and remove its entry from this index.
   Use `accepted, revised in part by NNNN` or `superseded by NNNN` for the status. List multiple
   successors separated by commas. Session briefs follow those numbers.
4. Add one entry under the appropriate heading. Keep proposals separate until accepted.
   Run `python3 tools/adr_index.py build` and `python3 tools/adr_index.py check`. Commit the decision,
   index and implementation together. Landing tools merge index entries by number.

## Process, tests and landing

- [0508 — Pass on the user's words, ask in game terms, decide small unseen things yourself](0508-pass-on-the-user-s-words-ask-in-game-terms-decide-small-unseen-things.md) · accepted · process, communication, map-edits, rooms
- [0019 — Remove a class of bug at its source; never fix one case at a time](0019-remove-bug-class-at-source.md) · accepted · process, architecture, bugs
- [0021 — Tests guard rules, not map state](0021-tests-guard-rules.md) · accepted · tests, process
- [0022 — No absolute paths in committed files; machine facts live in machine.conf](0022-no-absolute-paths.md) · accepted · tooling, process
- [0025 — The full verifier runs at night or when the user asks](0025-verifier-at-night-or-asked.md) · accepted · tests, verifier, process
- [0027 — After a landing, the user's own checkout is brought current](0027-users-checkout-current.md) · accepted · process, landing
- [0029 — Follow-up improvements to an accepted feature land without waiting for the user's look](0029-improvements-land-without-look.md) · accepted · process, acceptance
- [0032 — A ratchet rises only by the user's word, never to land a package](0032-ratchets-rise-only-by-users-word.md) · accepted · tests, ratchets, process
- [0037 — Outdated, duplicate or drifted tests are removed, not repaired](0037-remove-outdated-tests.md) · accepted · tests, process
- [0049 — Write the code and delete the old paths first, then one check round](0049-code-first-one-check-round.md) · accepted · process, bake, tests
- [0057 — Docs and ticket-record branches land without tests](0057-docs-land-without-tests.md) · accepted · landing, docs, process
- [0063 — No ticket reaches the user's acceptance unchecked: a verifier judges its pictures](0063-verify-tickets-on-pictures.md) · accepted, revised in part by 0370 · acceptance, tests, process
- [0064 — A ticket is judged on the whole room, never only the side or line it names](0064-judge-the-whole-room.md) · accepted, revised in part by 0370 · acceptance, map-edits, process
- [0070 — Iterate a bake change on pictures; run the tests once the look is right](0070-pictures-then-tests.md) · accepted · process, bake, tests, pictures
- [0080 — One gate, one bake: test the code before the bake, bake once, land that bake](0080-one-gate-one-bake.md) · accepted · process, bake, landing, tests
- [0514 — The knowledge repository holds game and lore studies, stays private and whole](0514-the-knowledge-repository-holds-game-and-lore-studies-stays-private-and.md) · accepted · process, docs, repositories
- [0137 — Counting checks warn in a band and fail past it; rule checks stay hard](0137-counting-checks-warn-in-a-band.md) · accepted, revised in part by 0149 · tests, landing, bake, process
- [0149 — Detector counts are report-only: a rise is analysed and filed as a ticket, never a landing failure](0149-detector-counts-are-report-only.md) · accepted · tests, landing, bake, process
- [0139 — Finish order: the five topics' features first, then bugs with their mapedits, mapedits last](0139-finish-order-features-then-bugs-then-mapedits.md) · accepted · process, landing
- [0417 — The game is alpha-ready when the backlog is at zero](0417-the-game-is-alpha-ready-when-the-backlog-is-at-zero.md) · accepted · goals, stabilize, verification, alpha
- [0418 — Worker types are defined once and written for every agent harness](0418-worker-types-are-defined-once-and-written-for-every-agent-harness.md) · accepted, revised in part by 0455 · process, sessions, tooling
- [0421 — Bakes run in two daily windows, 13:00 and 22:00](0421-bakes-run-in-two-daily-windows-13-00-and-22-00.md) · accepted · bake, landing, process
- [0140 — One builder: sessions only code and hand over; the coordinator merges and bakes, in batches](0140-one-builder-batched-bakes.md) · accepted · process, bake, landing
- [0143 — The laptop thinks, the desktop calculates; the desktop coordinator carries the queue when the laptop is off](0143-laptop-thinks-desktop-calculates.md) · accepted, revised in part by 0200 · process, tooling
- [0160 — Fresh agents and models by job: own session for short context-bound jobs, Sonnet workers for briefed work, Opus or Fable for an outside view](0160-fresh-agents-and-models-by-job.md) · accepted, revised in part by 0371, 0397, 0455 · process, agents, skills
- [0455 — Work runs in Opus subsessions and Codex only makes images](0455-work-runs-in-opus-subsessions-and-codex-only-makes-images.md) · accepted · process, sessions, agents
- [0161 — The request list is the one wish list and every model skill moves its row; the "built, not used" list is generated](0161-request-list-in-the-model-skills-usage-list-generated.md) · accepted · process, models, skills
- [0173 — GDScript is strictly typed: untyped and unsafe warnings are errors, rolled out folder by folder](0173-strict-gdscript-typing-unsafe-warnings-are-errors.md) · accepted · architecture, tooling, tests
- [0517 — A package is one record and one code, probed before its bake, resumed where it stopped](0517-a-package-is-one-record-and-one-code-probed-before-its-bake-resumed-wh.md) · accepted · landing, bake, process, tooling
- [0285 — A gate whose only reds are main's own passes a landing, and the landing names each one](0285-a-gate-whose-only-reds-are-main-s-own-passes-and-names-them.md) · accepted · landing, tests, process
- [0289 — The land stage is computed in every pass and keeps no result in the store](0289-the-land-stage-is-computed-in-every-pass-and-keeps-no-result-in-the-st.md) · accepted · bake, store, caches
- [0290 — A shared red is the same failing checks, not only the same test](0290-a-shared-red-is-the-same-failing-checks-not-only-the-same-test.md) · accepted · landing, tests, process
- [0294 — A landed ticket goes to the acceptance page without pictures only by the user's word, through `stage ID ask-user`](0294-a-ticket-no-picture-can-judge-goes-to-the-acceptance-page-by-the-user.md) · accepted · acceptance, verify, tickets, process
- [0306 — Live ticket state is events in a state repository written by the tools; topics are records](0306-live-ticket-state-is-events-in-a-state-repository-written-by-the-tools.md) · accepted, revised in part by 0366 and 0379 · process, tickets, landing, sessions
- [0311 — A piece that closes a side fades like a wall, never removed](0311-a-piece-that-closes-a-side-fades-like-a-wall-never-removed.md) · accepted · sides, camera, sight
- [0340 — Status questions, reports and replies share the message log](0340-status-questions-reports-and-replies-share-the-message-log.md) · accepted · process, sessions
- [0353 — A session keeps a board waiter and cannot stop with a message unread](0353-a-session-keeps-a-board-waiter-and-cannot-stop-with-a-message-unread.md) · accepted · process, sessions
- [0345 — The status page takes the user's acceptance and messages: clicks are events, records change only by accept apply](0345-the-status-page-takes-the-user-s-acceptance-and-messages.md) · accepted · process, tickets, acceptance, sessions
- [0358 — Finished track tickets live in a Done archive](0358-finished-track-tickets-live-in-a-done-archive.md) · accepted · process, tickets
- [0365 — Start from the assigned ticket and trace decisions through verification](0365-trace-decisions-from-ticket-to-verification.md) · accepted · process, sessions, tickets
- [0366 — Use the status board for all project messages](0366-use-the-status-board-for-all-project-messages.md) · accepted · process, sessions, tooling
- [0367 — Keep project guides factual and archive fully superseded decisions](0367-keep-project-guides-factual-and-archive-fully-superseded-decisions.md) · accepted · process, documentation
- [0512 — The coordinator is a durable role run by the board service in short runs, woken only by direct work](0512-the-coordinator-is-a-durable-role-run-by-the-board-service-in-short-ru.md) · accepted · process, sessions, tooling, landing
- [0510 — Workers started by the board are off; how they run when the user turns them on](0510-workers-started-by-the-board-are-off-how-they-run-when-the-user-turns.md) · accepted · process, sessions, tooling
- [0390 — Topic cards separate current work from report history](0390-topic-cards-separate-current-work-from-report-history.md) · accepted · process, sessions, tooling
- [0391 — Track readiness follows independent ticket dependencies](0391-track-readiness-follows-independent-ticket-dependencies.md) · accepted · process, sessions, tooling
- [0448 — Track the player outcome from discussion through review](0448-track-the-player-outcome-from-discussion-through-review.md) · accepted · process, sessions, tickets
- [0392 — Waiting only lists finished landing handovers](0392-waiting-only-lists-finished-landing-handovers.md) · accepted · process, sessions, tooling
- [0370 — Route new bugs and map edits by the evidence needed](0370-route-new-bugs-and-map-edits-by-the-evidence-needed.md) · accepted · tickets, verify, acceptance
- [0371 — Refine and independently review every new ticket against topic and regression criteria](0371-refine-and-independently-review-every-new-ticket-against-topic-and-reg.md) · accepted, revised in part by 0455 · process, tickets, tests, agents
- [0378 — A one-minute worker gate with broader checks at landing and in the verifier](0378-a-one-minute-worker-gate-with-broader-checks-at-landing-and-in-the-ver.md) · accepted, revised in part by 0409, 0436 · process, tests, landing
- [0379 — Reconcile active assignments separately from topic ownership](0379-reconcile-active-assignments-separately-from-topic-ownership.md) · accepted, revised in part by 0441 · process, tickets, sessions
- [0441 — Explicit in-progress and handed-over ticket stages, pickup assignment, and script-only ticket workflow](0441-explicit-in-progress-and-handed-over-ticket-stages-pickup-assignment-a.md) · accepted · process, tickets, sessions, tooling
- [0400 — Ticket records live on their own branch, apart from main](0400-ticket-records-live-on-their-own-branch-apart-from-main.md) · accepted · process, tickets, tooling
- [0409 — Before PLEASE LAND a branch runs the landing selection once](0409-before-please-land-a-branch-runs-the-landing-selection-once.md) · accepted, revised in part by 0436 · process, tests, landing
- [0436 — Fixed test lists for quick, land and full map gates](0436-fixed-test-lists-for-quick-land-and-full-map-gates.md) · accepted · process, tests, landing
- [0450 — A test declares what it needs, the phase follows, and the fixed lists schedule it](0450-a-test-declares-what-it-needs-the-phase-follows-and-the-fixed-lists-sc.md) · proposed · process, tests, bake
- [0437 — Third-party reviews use a paste-and-download bundle and always ask the user first](0437-third-party-reviews-use-a-paste-and-download-bundle-and-always-ask-the.md) · accepted · process, review, agents, tooling
- [0411 — Board messages go to one session; no broadcasts](0411-board-messages-go-to-one-session-no-broadcasts.md) · accepted · process, sessions, tooling
- [0412 — Skills and context load on demand; typed workers start small](0412-skills-and-context-load-on-demand-typed-workers-start-small.md) · accepted, revised in part by 0418, 0442 · process, sessions, tooling
- [0442 — Codex discovers one skill index and reads individual skills on demand](0442-codex-discovers-one-skill-index-and-reads-individual-skills-on-demand.md) · accepted · process, sessions, tooling

## Bake, data and map truth

- [0396 — A door needs both faces of a two-way side; the map is corrected where older maps show it](0396-a-door-needs-both-faces-of-a-two-way-side-and-the-map-is-corrected-whe.md) · accepted · doors, map, bake
- [0471 — What wins between Pandora, the room readings and the hand's edits](0471-what-wins-between-pandora-the-room-readings-and-the-hand-s-edits.md) · accepted · readings, layout, pandora, heights, overlays, tests
- [0010 — Edits are reversible overlay entries with provenance; later layers win field by field](0010-edits-are-overlay-entries.md) · accepted · overlays, map-edits, architecture
- [0470 — MMapper's core parses MUME inside the game; the client shows packages](0470-mmapper-s-core-parses-mume-inside-the-game-the-client-shows-packages.md) · accepted · mmapper, protocol, architecture, native, hud, repositories
- [0041 — The bake decides and draws every side, once](0041-bake-decides-every-side.md) · accepted · bake, sides, architecture
- [0047 — Readings use all of a room's data together, across rooms; the room name is the strongest](0047-readings-use-all-room-data.md) · accepted · readings, data
- [0050 — Bake order: carve water first, shape entrance land on final terrain, lay pieces last](0050-bake-order-water-first.md) · accepted · bake, water, entrances, sides
- [0051 — Bake-touching changes are batched into one package with one bake](0051-batch-bakes-into-one-package.md) · accepted · bake, landing, process
- [0055 — Never drop read data or look words because nothing draws them yet](0055-never-drop-data.md) · accepted · data, readings, props
- [0120 — Flags from MMapper are game facts: used as given, never inferred from or overridden by the text](0120-mmapper-flags-are-game-facts.md) · accepted · mmapper, readings, data
- [0473 — MUME's server id places the body; without one the core's sync guesses and marks it uncertain](0473-mume-s-server-id-places-the-body-without-one-the-core-s-sync-guesses-a.md) · accepted · mmapper, protocol, architecture
- [0175 — The client never writes tracked data; play knowledge arrives as reviewed updates](0175-the-client-never-writes-tracked-data-play-knowledge-arrives-as-reviewed-updates.md) · accepted · data, architecture, protocol
- [0474 — A release is one build of versioned packs in one manifest; only the engine is per platform](0474-a-release-is-one-build-of-versioned-packs-in-one-manifest-only-the-eng.md) · accepted · release, architecture, native, tooling
- [0468 — The launcher owns the install folder, takes only signed releases and never goes backwards by accident](0468-the-launcher-owns-the-install-folder-takes-only-signed-releases-and-ne.md) · accepted · release, launcher, architecture, security
- [0181 — The EmacEArt town pack lives in the private store and ships only inside the game](0181-emaceart-lives-in-the-private-store-shipped-inside-the-game-only.md) · accepted · release, assets, store
- [0183 — No build writes the checkout; every file a run makes lives in the user folder](0183-no-build-writes-the-checkout-every-file-a-run-makes-lives-in-the-user-folder.md) · accepted · release, architecture
- [0186 — Dwarven halls take their floor, pillars and ceiling by the kind of hall, from their words](0186-dwarven-halls-take-floors-pillars-and-ceilings-by-hall-kind.md) · accepted · rooms, floors, ceilings, dwarven
- [0190 — One hall has one floor and one ceiling; a painted ceiling is a smooth vault between stone ribs](0190-one-hall-has-one-floor-and-one-ceiling-a-painted-ceiling-is-a-smooth-v.md) · accepted · rooms, floors, ceilings, dwarven
- [0192 — The project is named Indemma](0192-the-project-is-named-indemma.md) · accepted · project, naming
- [0193 — The store splits into a library and a release store, flagged by code paths; releases are one base plus one delta](0193-the-store-splits-into-a-library-and-a-release-store-flagged-by-code-pa.md) · accepted · store, release, tooling
- [0196 — Play and test checkouts hold only the release set, a list in git; a used file missing from it fails the gate](0196-play-and-test-checkouts-hold-only-the-release-set-a-list-in-git-a-used.md) · accepted, revised in part by 0198 · store, release, tooling
- [0197 — One asset lifecycle command over the existing records: find, request, install, add, reserve, retire, release](0197-one-asset-lifecycle-command-over-the-existing-records-find-request-ins.md) · accepted · store, release, tooling, models
- [0198 — The open release assets go to a public repository, closed packs to a private one, the library stays private](0198-the-open-release-assets-go-to-a-public-repository-closed-packs-to-a-pr.md) · accepted · store, release, tooling
- [0475 — A release is a checked main commit on a v tag: one base, at most one delta, under MUME's wing](0475-a-release-is-a-checked-main-commit-on-a-v-tag-one-base-at-most-one-del.md) · accepted · release, distribution, tooling
- [0200 — One coordinator session leads and lands; either machine can host it](0200-one-coordinator-session-leads-and-lands-either-machine-can-host-it.md) · accepted · process, landing
- [0201 — A yes the user gave, passed on by another session of theirs, counts](0201-a-yes-the-user-gave-passed-on-by-another-session-of-theirs-counts.md) · accepted, revised in part by 0366 · process, channel
- [0203 — Outdoor up/down rooms that are truly stacked may sit on a storey](0203-outdoor-up-down-rooms-that-are-truly-stacked-may-sit-on-a-storey.md) · accepted · heights, layout
- [0204 — Study results that touch only docs or unread files land directly as text](0204-study-results-that-touch-only-docs-or-unread-files-land-directly-as-te.md) · accepted · process, studies
- [0206 — The Fable adviser role of ADR 0160 stands; an older "no Fable" note is void](0206-the-fable-adviser-role-of-adr-0160-stands.md) · accepted · process, agents
- [0209 — The logo screen stays until a character is in; online Play waits until the world can run](0209-the-logo-screen-stays-until-a-character-is-in-online-play-waits-until.md) · accepted · start-up, release, ui, launcher
- [0472 — Bake results live in one local piece store; a kept result is keyed by everything it read, and each kind has one writer](0472-bake-results-live-in-one-local-piece-store-a-kept-result-is-keyed-by-e.md) · accepted · bake, architecture, store, release
- [0478 — Every shader kind a start can draw compiles before the player enters; a warm start is proven by its stamp](0478-every-shader-kind-a-start-can-draw-compiles-before-the-player-enters-a.md) · accepted · start-up, render, shaders, perf, graphics
- [0469 — Models, rooms and the minimap are ready before Play, and stay in memory](0469-models-rooms-and-the-minimap-are-ready-before-play-and-stay-in-memory.md) · accepted · memory, perf, streaming, start-up, hud
- [0463 — Commands and text come first in every frame; scenery takes what is left, and is judged by both](0463-commands-and-text-come-first-in-every-frame-scenery-takes-what-is-left.md) · accepted · perf, input, streaming, combat, link, architecture
- [0255 — A room is keyed by its server id, else its MMapper id; never by the map file's hash or the room's words](0255-a-room-is-keyed-by-its-server-id-else-its-mmapper-id-never-by-the-map-hash.md) · accepted · overlays, keys, mmapper, architecture
- [0461 — The edge step is Python; edges are pieces of the store with one writer](0461-the-edge-step-is-python-edges-are-pieces-of-the-store-with-one-writer.md) · accepted · bake, architecture, store, edges
- [0291 — A height window's key holds per room exactly the values its solve takes](0291-a-height-window-s-key-holds-per-room-exactly-the-values-its-solve-take.md) · accepted · bake, store, caches
- [0465 — The lowest machine the release stands behind, and what it binds](0465-the-lowest-machine-the-release-stands-behind-and-what-it-binds.md) · accepted · release, render, shaders, perf, start-up, launcher
- [0466 — Heights sit on a 1/1024 grid, every solve starts clean and stops by connected part](0466-heights-sit-on-a-1-1024-grid-every-solve-starts-clean-and-stops-by-con.md) · accepted · bake, heights, solver, store
- [0467 — Land tiles are 8 cells and pure; planes tiles are 16 cells, chained in a fixed colour order](0467-land-tiles-are-8-cells-and-pure-planes-tiles-are-16-cells-chained-in-a.md) · accepted · bake, land, surface, store, perf
- [0265 — The map is our own text seed in git; MMapper's export is an import into it](0265-the-map-is-our-own-text-seed-in-git-mmapper-s-export-is-an-import-into.md) · accepted · map, mmapper, bake, architecture, store
- [0266 — The game loads a baked layout; it lays nothing out](0266-the-game-loads-a-baked-layout-it-lays-nothing-out.md) · accepted · bake, architecture, layout
- [0464 — The game reads the bake as Godot binaries: twins, row files and packed columns, through typed readers](0464-the-game-reads-the-bake-as-godot-binaries-twins-row-files-and-packed-c.md) · accepted · bake, release, store, perf, memory, architecture
- [0477 — A release ships its shaders baked for Forward+ and Mobile, on the Vulkan driver](0477-a-release-ships-its-shaders-baked-for-forward-and-mobile-on-the-vulkan.md) · accepted · release, render, start-up, tooling
- [0281 — A building's vacated town cell is a house; a street's is open ground](0281-a-building-s-vacated-town-cell-is-a-house-a-street-s-is-open-ground.md) · accepted · layout, land, map-edits
- [0300 — A room's storey is decided once, in the layout](0300-a-room-s-storey-is-decided-once-in-the-layout.md) · accepted · bake, layout, architecture
- [0312 — The far levels ship from the bake as BC3 tiles in parts under 100 MB](0312-the-far-levels-ship-from-the-bake-as-bc3-tiles-in-parts-under-100-mb.md) · accepted · bake, release, shaders, perf, store
- [0476 — The room you stand in is built whole first, then rooms outward, in small pieces](0476-the-room-you-stand-in-is-built-whole-first-then-rooms-outward-in-small.md) · accepted · perf, streaming, rooms
- [0459 — Each bake step owns a code folder, and a kept result is keyed by the code that ran for it](0459-each-bake-step-owns-a-code-folder-and-a-kept-result-is-keyed-by-the-co.md) · accepted · bake, store, perf, architecture
- [0458 — The bake is a chain of single Python steps, each in its own folder, told by the step before it what changed](0458-the-bake-is-a-chain-of-single-python-steps-each-in-its-own-folder-told.md) · accepted · bake, architecture, store, perf, process
- [0350 — The far tiles redraw only where the bytes their shader samples changed](0350-the-far-tiles-redraw-only-where-the-bytes-their-shader-samples-changed.md) · accepted · bake, shaders, perf, store
- [0462 — found.json is authored before the bake, read through one accessor and keyed by the data the bake reads](0462-found-json-is-authored-before-the-bake-read-through-one-accessor-and-k.md) · accepted · bake, architecture
- [0460 — Data is never code in a key: rooms arrive as pieces, tables stand beside the code, reads carry their read-time sum](0460-data-is-never-code-in-a-key-rooms-arrive-as-pieces-tables-stand-beside.md) · accepted · bake, perf, architecture
- [0360 — Start moving static room work into the bake alongside the bake split](0360-start-moving-static-room-work-into-the-bake-alongside-the-bake-split.md) · accepted · bake, perf, rooms
- [0361 — Try native unpacking for room tile meshes](0361-try-native-unpacking-for-room-tile-meshes.md) · accepted · perf, native
- [0428 — Rooms become baked chunks: every room's static parts made once, kept in RAM, a ring handed to the renderer; the live layer stays nodes](0428-rooms-become-baked-chunks-every-room-s-static-parts-made-once-kept-in.md) · accepted · bake, perf, streaming, rooms

## Land, layout and sides

- [0330 — A stair is of what its words or its rooms are built of; a stair model is the way itself](0330-a-stair-is-of-what-its-words-or-its-rooms-are-built-of-a-stair-model-i.md) · accepted · ways, models, bake
- [0180 — A village on a slope steps with the land: each house at the hill's height under it](0180-a-village-on-a-slope-steps-with-the-land-each-house-at-the-hill-s-heig.md) · accepted · miniatures, layout, land, bake, heights
- [0174 — Rivendell gets a house look of its own: white tile roofs, dark wood on pavilions, white stone and pale wood walls](0174-rivendell-house-kit-white-tile-roofs-and-pale-wood.md) · accepted · cities, roofs, kits, culture, elven
- [0005 — Pandora's z is only an order between rooms; heights come from heightmaps and descriptions](0005-pandora-z-is-an-order.md) · accepted · heights, pandora, land
- [0500 — A layout keeps exit directions first, and every arrow left is a defect](0500-a-layout-keeps-exit-directions-first-and-every-arrow-left-is-a-defect.md) · accepted · layout, exits, directions, miniatures, map-edits
- [0017 — One baked height field; every consumer reads one ground height](0017-one-baked-height-field.md) · accepted · heights, land, bake, architecture
- [0018 — Raise or lower an outdoor room by land or hand elevation, never by a storey](0018-no-storeys-for-outdoor-heights.md) · accepted, revised in part by 0203 · heights, layout, land
- [0033 — Where water stands far above its land, lower the water; never raise banks into aqueducts](0033-drop-rivers-not-raise-banks.md) · accepted · water, land, bake
- [0499 — Exits decide passage; the words decide what a closed side between lands looks like](0499-exits-decide-passage-the-words-decide-what-a-closed-side-between-lands.md) · accepted · sides, land, hills, canyons, mountains, exits, readings
- [0506 — How a way up or down is drawn: its kind, support and opening](0506-how-a-way-up-or-down-is-drawn-its-kind-support-and-opening.md) · accepted · ways, bridges, ladders, caves, layout, bake
- [0103 — A special place stands where the height readings put it; its bed never drops to the foot of its ways](0103-gem-stands-where-height-readings-put-it.md) · accepted · special-places, heights, readings
- [0108 — The room under a bridge is drawn under its deck, at the river's level, with the water running through](0108-room-under-a-bridge-drawn-under-its-deck.md) · accepted · water, layout, rooms
- [0168 — A crest's or canyon's member keeps the floor the ridge leaves it](0168-a-crest-or-canyon-member-keeps-the-floor-the-ridge-leaves-it.md) · accepted · land, canyons, bake, heights
- [0187 — A moved room leaves no trace at its old cell](0187-a-moved-room-leaves-no-trace-at-its-old-cell.md) · accepted · layout, land, miniatures, map-edits
- [0495 — A footprint's level is decided once by the bake, laid into the land where it is seated, and read by the game](0495-a-footprint-s-level-is-decided-once-by-the-bake-laid-into-the-land-whe.md) · accepted · bake, land, spaces
- [0443 — Summits follow descriptions and stand over their immediate surroundings](0443-summits-follow-descriptions-and-stand-over-their-immediate-surrounding.md) · accepted · land, hills, heights
- [0451 — A walked path across a canyon dips a little, it does not drop to the canyon's floor](0451-a-walked-path-across-a-canyon-dips-a-little-it-does-not-drop-to-the-ca.md) · accepted · land, canyons, bake, heights

## Ground, cover and roads

- [0213 — One line engine: every MUME line is recognised, ruled and routed once, in indemma-libs](0213-one-line-engine-recognise-the-player-s-rules-destinations.md) · accepted, revised in part by 0277, 0302 · log, ui, input, architecture, audio
- [0498 — Ground and plants come from the room's words, blend from room centres and carry an amount](0498-ground-and-plants-come-from-the-room-s-words-blend-from-room-centres-a.md) · accepted · land-cover, ground, readings, growth, placement, art
- [0503 — What may grow or stand on a room's walking area, ways and doors](0503-what-may-grow-or-stand-on-a-room-s-walking-area-ways-and-doors.md) · accepted · dial, land-cover, perf, trees
- [0074 — Dwarven floors: regular big squares for grand halls, an ashlar mix for lesser towns](0074-dwarven-floors-grand-and-common.md) · accepted · floors, culture, dwarves, art
- [0385 — Judge town paving scale against people and buildings](0385-judge-town-paving-scale-against-people-and-buildings.md) · accepted · roads, art, cities
- [0076 — Old country roads use round fieldstones; cut flagstones stay for places that ask](0076-round-fieldstone-country-roads.md) · accepted · roads, land-cover, art
- [0212 — A fact the player sees has one writer; the registry names it](0212-a-fact-the-player-sees-has-one-writer-the-registry-names-it.md) · accepted · architecture, bake, tests, process
- [0215 — A building is drawn as large as its plot and its people allow; far off it shrinks as the trees do](0215-a-building-is-drawn-as-large-as-its-plot-and-its-people-allow.md) · accepted · houses, models, distance, folk
- [0216 — A hand-chosen model is never dropped by a rule; the seat moves it, only a hand drops it](0216-a-hand-chosen-model-is-never-dropped-by-a-rule.md) · accepted · houses, models, bake, verify
- [0220 — No addons in what the game runs or ships; a tool that helps debug or test may be added](0220-addons-only-for-debugging-and-testing.md) · accepted · tools, verify, release
- [0221 — A delta carries each changed pack as unpacking instructions; the launcher rebuilds the pack](0221-a-delta-carries-each-changed-pack-as-unpacking-instructions-the-launch.md) · accepted · release, launcher

## Places: entrances, instances, caves and doors

- [0414 — The coast stands back from every dry room; decks, bridges and rooms of water keep their water](0414-the-coast-stands-back-from-every-dry-room-decks-bridges-and-rooms-of-w.md) · accepted · land, water, bake
- [0439 — House kit prototype uses one building plan and measured supports across views](0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) · accepted · houses, walls, terrain, doors, instances
- [0501 — Inside an instance touching rooms are separate buildings unless a hand says one_roof, and indoor rooms meet](0501-inside-an-instance-touching-rooms-are-separate-buildings-unless-a-hand.md) · accepted · rooms, roofs, instances, layout
- [0171 — Rivendell is shaped from the lore: the trial valley model retired, a deep gorge with falls, parts first, the instance kept](0171-rivendell-valley-from-the-lore-parts-first-instance-kept.md) · accepted · cities, icons, water, land, instances, special-places
- [0167 — Bree sits at the foot of a gentle Bree-hill with a steep back, ringed by its dike and hedge](0167-bree-on-its-hill-gentle-town-side-steep-back-dike-and-hedge.md) · accepted · cities, icons, land, instances
- [0502 — Instance, miniature or in place, and which rooms belong to one place](0502-instance-miniature-or-in-place-and-which-rooms-belong-to-one-place.md) · accepted · instances, miniatures, layout, cities, spaces, map-edits
- [0505 — Who owns a side: one wall a stretch, buildings and special rooms first, one ring round a town](0505-who-owns-a-side-one-wall-a-stretch-buildings-and-special-rooms-first-o.md) · accepted · sides, walls, bake, kits, cities, miniatures, special-places, houses
- [0493 — A doorway: the bake decides its look, the room's look before a fallback kit, and no arch without a wall on both sides](0493-a-doorway-the-bake-decides-its-look-the-room-s-look-before-a-fallback.md) · accepted · doors, openings, entrances, bake, edges
- [0504 — How a secret door or way is drawn, with Discovery off and on](0504-how-a-secret-door-or-way-is-drawn-with-discovery-off-and-on.md) · accepted · doors, secrets, discovery, ways
- [0494 — A way into a cave or instance is read from the words, seated in the land and kept modest](0494-a-way-into-a-cave-or-instance-is-read-from-the-words-seated-in-the-lan.md) · accepted · entrances, instances, caves, land, water, bake
- [0492 — A fall death trap is an undrawn cleft with a skull post; other death traps draw as their words say](0492-a-fall-death-trap-is-an-undrawn-cleft-with-a-skull-post-other-death-tr.md) · accepted · deathtraps, caves, rooms, land
- [0083 — Cave structure hints become the shell's shape; no archway objects in caves](0083-cave-hints-become-shape.md) · accepted · caves, doors, special-places
- [0087 — The Blue Mountains mines stay a separate instance and get no work](0087-blue-mountains-mines-left-alone.md) · accepted · blue-mountains, instances
- [0091 — A grown cavern keeps its formation density: the count scales with its area, each piece at normal size](0091-formations-scale-with-grown-cavern.md) · accepted · caves, scale, props
- [0093 — A room that is a landmark building is drawn inside that building's own model](0093-summit-room-inside-its-landmark-model.md) · accepted · special-places, models, instances
- [0095 — The Ancient Broken Road caves keep their instance layouts and join the cave shell; orc and carved kits are cave rock](0095-abr-caves-keep-their-layout-in-the-shell.md) · accepted · caves, layout, kits
- [0129 — Special places get models by combined prominence; HIDDEN outside doors stay hidden in the model](0129-special-places-ranked-by-combined-prominence.md) · accepted, revised in part by 0504 · special-places, models, doors
- [0136 — A room named as a cave is cave rock, whatever built kit it wears](0136-cave-named-rooms-are-rock.md) · accepted · caves, walls, bake
- [0150 — Moria's built rooms keep the dwarven kit; only natural caves are rock](0150-moria-built-rooms-keep-the-dwarven-kit.md) · accepted, revised in part by 0456 · caves, culture, dwarves, kits, bake
- [0456 — Each Moria room is a dwarven hall or a cavern by its whole description and terrain](0456-each-moria-room-is-a-dwarven-hall-or-a-cavern-by-its-whole-description.md) · accepted · caves, culture, dwarves, kits, readings
- [0144 — A found place's family follows its words: dens, graves, perches and patches are no houses](0144-found-family-follows-its-words.md) · accepted · spaces, rooms, land
- [0331 — A side piece's model variant is a column the bake decides; the game only draws it](0331-a-side-piece-s-model-variant-is-a-column-the-bake-decides.md) · accepted · sides, bake, props, variety
- [0146 — A house's socket is the land levelled under the model, in the land's own surface](0146-a-house-socket-is-the-land-levelled-under-the-model.md) · accepted · houses, models
- [0496 — Fornost: the town, the ruins west of it and the Old Castle on its own hill](0496-fornost-the-town-the-ruins-west-of-it-and-the-old-castle-on-its-own-hi.md) · accepted · instances, special-places, models, walls, culture, entrances, land
- [0158 — An icon between two rooms stays out of their middle thirds](0158-an-icon-between-two-rooms-keeps-out-of-their-middles.md) · accepted · entrances, instances, icons
- [0154 — City icons are done in order: Fornost, Tharbad, Bree, Rivendell](0154-city-icons-order-fornost-tharbad-bree-rivendell.md) · accepted · cities, instances, entrances, process
- [0246 — The character sheet shows the stats as MUME prints them; the rest in one fold-out](0246-the-character-sheet-shows-the-stats-as-mume-prints-them-the-rest-in-on.md) · accepted · ui, hud, sheet
- [0497 — A front stair stands inside its room's block, or the room's flat ground reaches it at a face](0497-a-front-stair-stands-inside-its-room-s-block-or-the-room-s-flat-ground.md) · accepted · bake, ways

## Models, houses and kits

- [0395 — Prop kinds with a spacing choose their slot before a room's other loose props](0395-prop-kinds-with-a-spacing-choose-their-slot-before-a-room-s-other-loos.md) · accepted · props, lamps, bake
- [0332 — A hand-chosen bridge model is never swapped out by a fix or a verifier](0332-a-hand-chosen-bridge-model-is-never-swapped-out-by-a-fix-or-a-verifier.md) · accepted · models, bridges, verify, hand
- [0384 — City houses share roofed models and reusable architectural pieces](0384-city-house-kit.md) · accepted · cities, houses, kits, roofs
- [0382 — Build the Prancing Pony at Bree scale and use its look across Bree](0382-build-the-prancing-pony-at-bree-scale-and-use-its-look-across-bree.md) · accepted · cities, houses, walls
- [0337 — Frozen room contents seed static props from fixtures](0337-frozen-room-contents-seed-static-props-from-fixtures.md) · accepted · props, bake
- [0485 — Use what exists first, spend only on the user's yes, and keep every raw source in keep/](0485-use-what-exists-first-spend-only-on-the-user-s-yes-and-keep-every-raw.md) · accepted · models, meshy, spending, store, assets, landing
- [0151 — A model named by hand for a room is drawn as told; the land is shaped to fit it](0151-a-hand-model-row-is-authoritative.md) · accepted · models, placement, land, bake
- [0490 — Walls wear their builders' kit, one dressing a complex; a proven cave, passage or mine is cut or natural rock](0490-walls-wear-their-builders-kit-one-dressing-a-complex-a-proven-cave-pas.md) · accepted · kits, walls, culture, caves, blue-mountains, tests
- [0062 — An outdoor house is a model on a flat socket, with its inside apart](0062-house-model-on-socket.md) · accepted · houses, models, land
- [0484 — New models are close to reality, muted and worn, made whole at a fitting triangle count, by Meshy t2.5 or Tripo](0484-new-models-are-close-to-reality-muted-and-worn-made-whole-at-a-fitting.md) · accepted · models, art, meshy, tripo, performance, figures, special-places, spending
- [0085 — Every free-standing building is an outside model plus a separate inside, sized by its kind](0085-free-standing-building-model-plus-inside.md) · accepted, revised in part by 0215 · houses, models, instances
- [0482 — Hobbit looks belong to the Shire and to rooms named as hobbit homes; elsewhere a building wears its own place's culture](0482-hobbit-looks-belong-to-the-shire-and-to-rooms-named-as-hobbit-homes-el.md) · accepted · houses, culture, walls
- [0128 — No small cottage pieces in cities; more houses means models sized for our rooms](0128-no-small-cottages-in-cities.md) · accepted · cities, houses, models
- [0133 — Model variety is stable per place: chosen by fit, room words and a hash of the room, never at random](0133-model-variety-stable-per-place.md) · accepted · models, props, placement
- [0134 — An open-world building is a model on a level socket, never kit walls on the land](0134-open-world-houses-are-models-on-sockets.md) · accepted · houses, walls, models
- [0135 — A settlement's own side on the open land is a row of houses, its words' course, or open; never a kit wall](0135-town-side-on-open-land-is-houses-not-kit.md) · accepted · walls, sides, houses, cities
- [0163 — A house stands outside its doorway; inside its room only against the wall, clear of the core](0163-house-fronts-stand-outside.md) · accepted · houses, placement
- [0208 — The Kenney and Quaternius kits are retired; their seven animals stay only as clip sources](0208-the-kenney-and-quaternius-kits-are-retired-their-seven-animals-stay-on.md) · accepted · models, kits, animation, assets
- [0210 — Hand items are exact and never dropped; wall lights and banners by a wall-bay rule](0210-hand-items-are-exact-and-never-dropped.md) · accepted · props, placement, hand
- [0222 — A ticket that changes only tests or tools closes on its evidence, not on the acceptance page](0222-a-ticket-that-changes-only-tests-or-tools-closes-on-its-evidence.md) · accepted, revised in part by 0371 · verify, tickets
- [0223 — No message from outside can break the engine, the game or the renderer](0223-no-message-from-outside-can-break-the-engine-the-game-or-the-renderer.md) · accepted · network, client, protocol, tests
- [0231 — One owner decides which people built a room (place.people)](0231-one-owner-decides-which-people-built-a-room-place-people.md) · accepted · houses, culture, bake, models, facts
- [0487 — What a rule decides about a house lives in the census layer, under the hand; the hand layer holds a person's lines only](0487-what-a-rule-decides-about-a-house-lives-in-the-census-layer-under-the.md) · accepted · houses, models, hand, overlays
- [0254 — A model made for a mob is bound to it exactly; nothing unused ships](0254-a-model-made-for-a-mob-is-bound-to-it-exactly-nothing-unused-ships.md) · accepted · models, assets, release, store
- [0318 — Any prop may stand anywhere: a piece with a gem block is no gem-only piece](0318-any-prop-may-stand-anywhere.md) · accepted · props, gems
- [0386 — Prove city houses in blocks before the Bree art and regional rollout](0386-prove-city-houses-in-blocks-before-the-bree-art-and-regional-rollout.md) · accepted · cities, houses, kits, process
- [0425 — A named house model is scaled evenly to fit inside its drawn box](0425-a-named-house-model-is-scaled-evenly-to-fit-inside-its-drawn-box.md) · accepted · houses, models, placement, bake
- [0432 — A lone room up a tree is one tree model from outside and its deck inside](0432-a-lone-room-up-a-tree-is-one-tree-model-from-outside-and-its-deck-insi.md) · accepted · trees, bake, models
- [0440 — A miniature named for one tree stands in a trunk with its opening at the way](0440-a-miniature-named-for-one-tree-stands-in-a-trunk-with-its-opening-at-t.md) · accepted · trees, miniatures, bake, models

## Look, view and interface

- [0381 — Left drag pans the main view and artwork sits under the minimap](0381-left-drag-pans-the-main-view-and-room-controls-move-under-the-minimap.md) · accepted · ui, camera, hud
- [0341 — Ship three OFL fonts for the interface: Spectral, Fira Sans and JetBrains Mono](0341-shipped-three-font-stack-spectral-fira-sans-jetbrains-mono.md) · accepted · hud, ui, theme, fonts, assets
- [0342 — Subtle procedural window ornaments follow character side (White Side vs Dark Side) and palettes use a lifted 3-tier surface ramp](0342-character-aware-procedural-window-ornaments-white-vs-dark-side.md) · accepted · hud, palette, theme, settings, ui
- [0344 — The HUD keeps room awareness visible while dialogs are open](0344-core-hud-keeps-room-awareness-visible.md) · accepted · hud, ui, settings
- [0347 — Heard rescue calls and Save's pick are quick action buttons](0347-heard-rescue-calls-and-save-s-pick-are-quick-action-buttons.md) · accepted · hud, input, ui
- [0301 — The interface offers three palettes, Westmarch the default; no ornaments and no frame levels](0301-three-palettes-westmarch-the-default-no-ornaments-and-no-frame-levels.md) · accepted, revised in part by 0342 · hud, palette, theme, settings, guide
- [0250 — Bug tickets carry engine errors and system information; change requests do not](0250-bug-tickets-carry-engine-errors-and-system-information-change-requests.md) · accepted · privacy, ui
- [0438 — Request pictures show the whole screen, HUD and text included](0438-request-pictures-show-the-whole-screen-hud-and-text-included.md) · accepted · privacy, ui, requests
- [0224 — Windows' type is one step over the HUD's, and list rows are at the controls' size](0224-windows-type-one-step-over-the-hud.md) · accepted · ui, hud
- [0225 — One UI scale setting; Auto grows half as fast as the window](0225-one-ui-scale-setting-auto-grows-half-as-fast.md) · accepted · ui, hud
- [0226 — Tooltips in play name things; they never explain](0226-tooltips-name-never-explain.md) · accepted; amended 2026-12-03 (game-information hovers explain) · ui, hud
- [0227 — One highlight for everything pressable; the character list's columns; the loading bar is one line](0227-one-highlight-character-list-columns-one-loading-line.md) · accepted · ui, hud
- [0003 — Nature has no straight lines; the land itself is the cliff](0003-no-straight-lines-in-nature.md) · accepted · art, land, sides
- [0011 — Discovery hides everything not yet discovered](0011-discovery-hides-undiscovered.md) · accepted · discovery, ui
- [0012 — Muted, earthy Tolkien art that keeps the map readable](0012-muted-tolkien-art.md) · accepted · art
- [0031 — Mobile on integrated GPUs, Forward+ on discrete; Compatibility is a fallback, not a target](0031-renderer-by-gpu.md) · accepted · rendering, performance
- [0258 — Shadow cascades are a graphics setting; the perf tours run 2](0258-shadow-cascades-are-a-graphics-setting.md) · accepted · perf, rendering
- [0259 — A ruin with a chosen model stands it](0259-a-ruin-with-a-chosen-model-stands-it.md) · accepted · houses, models, roofs
- [0069 — A landscape camera and a distance dial, measured from the figure](0069-landscape-camera-and-distance-dial.md) · accepted · camera, scale, dial, rendering
- [0075 — References come from Tolkien's text, the Jackson films, fan art and games; never Rings of Power](0075-tolkien-sources-not-rings-of-power.md) · accepted · art, references
- [0479 — A huge hall or cavern gets bigger rooms; a scaled play zone only where rooms cannot grow, with the user's say](0479-a-huge-hall-or-cavern-gets-bigger-rooms-a-scaled-play-zone-only-where.md) · accepted · scale, caves, blue-mountains, layout
- [0090 — The default figure is a playable-race model](0090-default-figure-playable-race.md) · accepted · figures, models
- [0092 — A model turns see-through only while it really covers the figure](0092-model-fades-only-when-it-covers-the-figure.md) · accepted · rendering, camera, models
- [0106 — An area coat (ice, frost, snow) covers lightly and is graded over the whole area](0106-area-coats-cover-lightly-across-the-area.md) · accepted · art, caves, rendering
- [0107 — Wall art takes its walls, size, medium and culture from the room's words; no size cap](0107-wall-art-follows-the-room-words.md) · accepted · props, readings, art
- [0113 — Everyone in the room stands in front of the player; nothing is placed or told relative to the player's back](0113-everyone-in-the-room-in-front-of-the-player.md) · accepted · figures, camera, ui
- [0114 — Atmosphere eases off as the camera pulls back; it never costs the user the map](0114-atmosphere-eases-off-as-the-camera-pulls-back.md) · accepted · rendering, camera, art
- [0115 — No extra tooltips in play mode; explanations belong in the editor](0115-no-extra-tooltips-in-play-mode.md) · accepted; superseded in part by 0226 · ui, hud
- [0116 — Text in the 3D scene stays small, constant on screen and short, and fades when far](0116-screen-text-small-constant-short.md) · accepted · ui, hud, rendering
- [0483 — Every key is a rebindable binding; a plain letter acts, Ctrl sets, Alt is the alternative](0483-every-key-is-a-rebindable-binding-a-plain-letter-acts-ctrl-sets-alt-is.md) · accepted · ui, input, hud, client
- [0124 — Lore texts stop before The Hobbit (T.A. 2941)](0124-lore-texts-stop-before-the-hobbit.md) · accepted · references, lore
- [0125 — Sunrise and sunset messages matter by the player's race](0125-sun-messages-rank-by-race.md) · accepted · log, hud
- [0148 — Every input is a binding to a command; there is no key table](0148-every-input-is-a-binding-to-a-command.md) · accepted, revised in part by 0359 · ui, input
- [0156 — An #action may send to MUME; the Gags are #gag actions](0156-an-action-may-send-to-mume.md) · accepted · ui, input, log
- [0480 — Config has three levels, system, core and character, joined by includes; starters are copied once and hold nobody's habits](0480-config-has-three-levels-system-core-and-character-joined-by-includes-s.md) · accepted · input, ui, client
- [0162 — Read-only game data lives under `$gmcp.` (what the game sends) and `$map.` (the local map); a door's word follows a Discovery setting](0162-read-only-game-data-gmcp-and-map-roots-door-word-by-discovery.md) · accepted, revised in part by 0164 · input, ui, doors, discovery, protocol
- [0164 — Door lines are plain lines over `$map.door` and `$door`; no `#door` command, and a door line is never refused](0164-doors-by-variable-no-door-command-never-refused.md) · accepted · input, doors, discovery
- [0165 — Menu cleanup: the rules files live in the Keys and aliases footer; Load map XML and Save the mob database leave the menu as commands](0165-menu-cleanup-rules-in-keys-window-map-and-mob-save-off-the-menu.md) · accepted · ui, input, menus
- [0184 — Game messages: one place table decides where each is shown; the community timer tables may be copied as they are](0184-game-messages-one-place-table-and-community-effect-timings.md) · accepted, revised in part by 0213 · hud, ui, protocol
- [0191 — Effects split: troubles in a right-edge column that grows upward, good effects in the row under the portrait](0191-effects-split-troubles-in-a-right-edge-column-that-grows-upward-good-e.md) · accepted · hud, ui
- [0195 — Windows use a larger type scale than the in-play HUD](0195-windows-use-a-larger-type-scale-than-the-in-play-hud.md) · accepted, revised in part by 0224 · ui, hud
- [0264 — Spell effects are muted and short, grow with the spell's level, and one fx player draws them](0264-spell-effects-are-muted-and-short-grow-with-the-spell-s-level-and-one.md) · accepted · combat, rendering, effects
- [0268 — A spell's impact is drawn on the one struck at its answer; harm and dispel evil centre there](0268-a-spell-s-impact-is-drawn-on-the-one-struck-at-its-answer-harm-and-dis.md) · accepted · combat, rendering, effects
- [0270 — The render scale follows the main view's GPU time, in the menu's steps, floor 50 %](0270-the-render-scale-follows-the-main-view-s-gpu-time.md) · accepted · perf, rendering
- [0271 — The held set is generated from the game's catalogues; a kind drawn but not held is logged, not recorded](0271-the-held-set-is-generated-from-the-game-s-catalogues-a-kind-drawn-but.md) · accepted · start-up, render, perf
- [0272 — UI logic stays code and data; players get event rules later; sounds start from typed events and the #audio command](0272-ui-logic-stays-code-and-data-players-get-event-rules-later-sounds-star.md) · accepted · architecture, audio, client, input
- [0274 — The zone music ships under CC BY-SA 4.0 in the base release, while alpha testing only](0274-the-zone-music-ships-under-cc-by-sa-4-0-in-the-base-release-while-alph.md) · accepted · assets, audio, release
- [0275 — A spell's sound is its group and its caster's voice, each with one owner](0275-a-spell-s-sound-is-its-group-and-its-caster-s-voice-each-with-one-owne.md) · accepted · combat, effects, sound
- [0276 — The sound strip is mute plus one panel with a tick and a slider per channel](0276-the-sound-strip-is-mute-plus-one-panel-with-a-tick-and-a-slider-per-ch.md) · accepted · ui, hud, audio
- [0277 — One store and one pass for the player's line rules now; the matcher stays in the client until FEAT.456](0277-one-store-and-one-pass-for-the-player-s-line-rules-now-the-matcher-sta.md) · accepted · log, ui, input, architecture
- [0302 — The client language stays powwow form; one line engine in the libraries; config in four layers on disk](0302-the-client-language-stays-powwow-form-one-line-engine-in-the-libraries.md) · accepted · input, ui, log, architecture, client
- [0486 — Every MUME character has one profile under its MUME name; offline characters are a kind of their own](0486-every-mume-character-has-one-profile-under-its-mume-name-offline-chara.md) · accepted · ui, profile, start-up, client
- [0319 — Start and service window sections fit their window](0319-start-and-service-window-sections-fit-their-window.md) · accepted · ui, profile, start-up
- [0372 — Graphics shows the active lighting and shadow choices and explains their cost](0372-graphics-shows-the-active-lighting-and-shadow-choices-and-explains-the.md) · accepted · rendering, settings, perf
- [0373 — A living hand-painted atlas changes artistic treatment with viewing distance](0373-a-living-hand-painted-atlas-changes-artistic-treatment-with-viewing-di.md) · accepted · art, camera, rendering
- [0374 — Zones and places get proofread art briefs and repeated looksmaxing rounds](0374-zones-and-places-get-proofread-art-briefs-and-repeated-looksmaxing-rou.md) · accepted · art, rooms, process
- [0449 — Settlement studies prove relationships across views](0449-settlement-studies-prove-relationships-across-views.md) · accepted · art, rooms, process
- [0377 — The atlas keeps the height of the 3D world](0377-the-atlas-keeps-the-height-of-the-3d-world.md) · accepted · art, camera, rendering, heights
- [0380 — Local sound and reverb follow the listener through known open exits](0380-local-sound-and-reverb-follow-the-listener-through-known-open-exits.md) · accepted · audio, sound, doors
- [0393 — The group view: one owner of how each group member is shown](0393-the-group-view-one-owner-of-how-each-group-member-is-shown.md) · accepted · hud, ui, settings
- [0394 — Room Info's default width is the log column; the user drags it freely](0394-room-info-s-default-width-is-the-log-column-the-user-drags-it-freely.md) · accepted · hud, room-info, layout
- [0433 — The information window is the track, locate and scout window: a background window fed by a table of commands](0433-the-information-window-is-the-track-locate-and-scout-window-a-backgrou.md) · accepted · hud, log, transcript, windows
- [0435 — Game windows move and resize, and keep their place between starts](0435-game-windows-move-and-resize-and-keep-their-place-between-starts.md) · accepted · hud, ui, windows, layout, settings

## Proposals

- [0415 — Side tiles become baked chunks: a Python step decides model-free rows per tile, the game fills ready buffers](0415-side-tiles-become-baked-chunks-a-python-step-decides-model-free-rows-p.md) · accepted · bake, perf, walls
- [0253 — Every session hands self-contained work to fresh sub-sessions, by a full brief and checked on return](0253-every-session-hands-self-contained-work-to-fresh-sub-sessions.md) · proposed · process, agents, skills
- [0296 — Release notes ride in the signed manifest, and a reporter is thanked by name only if they opted in](0296-release-notes-ride-in-the-signed-manifest-and-a-reporter-is-thanked-by.md) · proposed · release, launcher, privacy, tickets
- [0002 — A space is a local frame with members and Portals, not an anchored room](0002-space-is-a-local-frame.md) · proposed (the user, 2026-10-21, FEAT.76 grilling); the design is FEAT.83. · spaces, layout, architecture
- [0060 — One room database as the source of every room input](0060-one-room-database.md) · proposed · data, readings, architecture
- [0375 — Bree reads through hill, hedge and road, the Pony through its five rooms](0375-bree-reads-through-hill-hedge-and-road-the-pony-through-its-five-rooms.md) · proposed · art, cities, rooms
- [0376 — Try the atlas beyond the aerial view in the open world](0376-try-the-atlas-beyond-the-aerial-view-in-the-open-world.md) · proposed · art, camera, rendering

## By tag

- **acceptance**: 0029, 0063, 0064, 0294, 0345, 0370
- **agents**: 0160, 0206, 0253, 0371, 0437, 0455
- **alpha**: 0417
- **animation**: 0208
- **architecture**: 0002, 0010, 0017, 0019, 0041, 0060, 0173, 0175, 0183, 0212, 0213, 0255, 0265, 0266, 0272, 0277, 0300, 0302, 0458, 0459, 0460, 0461, 0462, 0463, 0464, 0468, 0470, 0472, 0473, 0474
- **art**: 0003, 0012, 0074, 0075, 0076, 0106, 0107, 0114, 0373, 0374, 0375, 0376, 0377, 0385, 0449, 0484, 0498
- **assets**: 0181, 0208, 0254, 0274, 0341, 0485
- **audio**: 0213, 0272, 0274, 0276, 0380
- **bake**: 0017, 0033, 0041, 0049, 0050, 0051, 0070, 0080, 0136, 0137, 0140, 0149, 0150, 0151, 0168, 0180, 0212, 0216, 0231, 0265, 0266, 0289, 0291, 0300, 0312, 0330, 0331, 0337, 0350, 0360, 0395, 0396, 0414, 0415, 0421, 0425, 0428, 0432, 0440, 0450, 0451, 0458, 0459, 0460, 0461, 0462, 0464, 0466, 0467, 0472, 0493, 0494, 0495, 0497, 0505, 0506, 0517
- **blue-mountains**: 0087, 0479, 0490
- **bridges**: 0332, 0506
- **bugs**: 0019
- **caches**: 0289, 0291
- **camera**: 0069, 0092, 0113, 0114, 0311, 0373, 0376, 0377, 0381
- **canyons**: 0168, 0451, 0499
- **caves**: 0083, 0091, 0095, 0106, 0136, 0150, 0456, 0479, 0490, 0492, 0494, 0506
- **ceilings**: 0186, 0190
- **channel**: 0201
- **cities**: 0128, 0135, 0154, 0167, 0171, 0174, 0375, 0382, 0384, 0385, 0386, 0502, 0505
- **client**: 0223, 0272, 0302, 0480, 0483, 0486
- **combat**: 0264, 0268, 0275, 0463
- **communication**: 0508
- **culture**: 0074, 0150, 0174, 0231, 0456, 0482, 0490, 0496
- **data**: 0047, 0055, 0060, 0120, 0175
- **deathtraps**: 0492
- **dial**: 0069, 0503
- **directions**: 0500
- **discovery**: 0011, 0162, 0164, 0504
- **distance**: 0215
- **distribution**: 0475
- **docs**: 0057, 0514
- **documentation**: 0367
- **doors**: 0083, 0129, 0162, 0164, 0380, 0396, 0439, 0493, 0504
- **dwarven**: 0186, 0190
- **dwarves**: 0074, 0150, 0456
- **edges**: 0461, 0493
- **effects**: 0264, 0268, 0275
- **elven**: 0174
- **entrances**: 0050, 0154, 0158, 0493, 0494, 0496
- **exits**: 0499, 0500
- **facts**: 0231
- **figures**: 0090, 0113, 0484
- **floors**: 0074, 0186, 0190
- **folk**: 0215
- **fonts**: 0341
- **gems**: 0318
- **goals**: 0417
- **graphics**: 0478
- **ground**: 0498
- **growth**: 0498
- **guide**: 0301
- **hand**: 0210, 0332, 0487
- **heights**: 0005, 0017, 0018, 0103, 0168, 0180, 0203, 0377, 0443, 0451, 0466, 0471
- **hills**: 0443, 0499
- **houses**: 0062, 0085, 0128, 0134, 0135, 0146, 0163, 0215, 0216, 0231, 0259, 0382, 0384, 0386, 0425, 0439, 0482, 0487, 0505
- **hud**: 0115, 0116, 0125, 0184, 0191, 0195, 0224, 0225, 0226, 0227, 0246, 0276, 0301, 0341, 0342, 0344, 0347, 0381, 0393, 0394, 0433, 0435, 0469, 0470, 0483
- **icons**: 0158, 0167, 0171
- **input**: 0148, 0156, 0162, 0164, 0165, 0213, 0272, 0277, 0302, 0347, 0463, 0480, 0483
- **instances**: 0085, 0087, 0093, 0154, 0158, 0167, 0171, 0439, 0494, 0496, 0501, 0502
- **keys**: 0255
- **kits**: 0095, 0150, 0174, 0208, 0384, 0386, 0456, 0490, 0505
- **ladders**: 0506
- **lamps**: 0395
- **land**: 0003, 0005, 0017, 0018, 0033, 0062, 0144, 0151, 0167, 0168, 0171, 0180, 0187, 0281, 0414, 0443, 0451, 0467, 0492, 0494, 0495, 0496, 0499
- **land-cover**: 0076, 0498, 0503
- **landing**: 0027, 0051, 0057, 0080, 0137, 0139, 0140, 0149, 0200, 0285, 0290, 0306, 0378, 0409, 0421, 0436, 0485, 0512, 0517
- **launcher**: 0209, 0221, 0296, 0465, 0468
- **layout**: 0002, 0018, 0095, 0108, 0180, 0187, 0203, 0266, 0281, 0300, 0394, 0435, 0471, 0479, 0500, 0501, 0502, 0506
- **link**: 0463
- **log**: 0125, 0156, 0213, 0277, 0302, 0433
- **lore**: 0124
- **map**: 0265, 0396
- **map-edits**: 0010, 0064, 0187, 0281, 0500, 0502, 0508
- **memory**: 0464, 0469
- **menus**: 0165
- **meshy**: 0484, 0485
- **miniatures**: 0180, 0187, 0440, 0500, 0502, 0505
- **mmapper**: 0120, 0255, 0265, 0470, 0473
- **models**: 0062, 0085, 0090, 0092, 0093, 0128, 0129, 0133, 0134, 0146, 0151, 0161, 0197, 0208, 0215, 0216, 0231, 0254, 0259, 0330, 0332, 0425, 0432, 0440, 0484, 0485, 0487, 0496
- **mountains**: 0499
- **naming**: 0192
- **native**: 0361, 0470, 0474
- **network**: 0223
- **openings**: 0493
- **overlays**: 0010, 0255, 0471, 0487
- **palette**: 0301, 0342
- **pandora**: 0005, 0471
- **perf**: 0258, 0270, 0271, 0312, 0350, 0360, 0361, 0372, 0415, 0428, 0458, 0459, 0460, 0463, 0464, 0465, 0467, 0469, 0476, 0478, 0503
- **performance**: 0031, 0484
- **pictures**: 0070
- **placement**: 0133, 0151, 0163, 0210, 0425, 0498
- **privacy**: 0250, 0296, 0438
- **process**: 0019, 0021, 0022, 0025, 0027, 0029, 0032, 0037, 0049, 0051, 0057, 0063, 0064, 0070, 0080, 0137, 0139, 0140, 0143, 0149, 0154, 0160, 0161, 0200, 0201, 0204, 0206, 0212, 0253, 0285, 0290, 0294, 0306, 0340, 0345, 0353, 0358, 0365, 0366, 0367, 0371, 0374, 0378, 0379, 0386, 0390, 0391, 0392, 0400, 0409, 0411, 0412, 0418, 0421, 0436, 0437, 0441, 0442, 0448, 0449, 0450, 0455, 0458, 0508, 0510, 0512, 0514, 0517
- **profile**: 0319, 0486
- **project**: 0192
- **props**: 0055, 0091, 0107, 0133, 0210, 0318, 0331, 0337, 0395
- **protocol**: 0162, 0175, 0184, 0223, 0470, 0473
- **ratchets**: 0032
- **readings**: 0047, 0055, 0060, 0103, 0107, 0120, 0456, 0471, 0498, 0499
- **references**: 0075, 0124
- **release**: 0181, 0183, 0193, 0196, 0197, 0198, 0209, 0220, 0221, 0254, 0274, 0296, 0312, 0464, 0465, 0468, 0472, 0474, 0475, 0477
- **render**: 0271, 0465, 0477, 0478
- **rendering**: 0031, 0069, 0092, 0106, 0114, 0116, 0258, 0264, 0268, 0270, 0372, 0373, 0376, 0377
- **repositories**: 0470, 0514
- **requests**: 0438
- **review**: 0437
- **roads**: 0076, 0385
- **roofs**: 0174, 0259, 0384, 0501
- **room-info**: 0394
- **rooms**: 0108, 0144, 0186, 0190, 0360, 0374, 0375, 0428, 0449, 0476, 0492, 0501, 0508
- **scale**: 0069, 0091, 0479
- **secrets**: 0504
- **security**: 0468
- **sessions**: 0306, 0340, 0345, 0353, 0365, 0366, 0379, 0390, 0391, 0392, 0411, 0412, 0418, 0441, 0442, 0448, 0455, 0510, 0512
- **settings**: 0301, 0342, 0344, 0372, 0393, 0435
- **shaders**: 0312, 0350, 0465, 0478
- **sheet**: 0246
- **sides**: 0003, 0041, 0050, 0135, 0311, 0331, 0499, 0505
- **sight**: 0311
- **skills**: 0160, 0161, 0253
- **solver**: 0466
- **sound**: 0275, 0380
- **spaces**: 0002, 0144, 0495, 0502
- **special-places**: 0083, 0093, 0103, 0129, 0171, 0484, 0496, 0505
- **spending**: 0484, 0485
- **stabilize**: 0417
- **start-up**: 0209, 0271, 0319, 0465, 0469, 0477, 0478, 0486
- **store**: 0181, 0193, 0196, 0197, 0198, 0254, 0265, 0289, 0291, 0312, 0350, 0458, 0459, 0461, 0464, 0466, 0467, 0472, 0485
- **streaming**: 0428, 0463, 0469, 0476
- **studies**: 0204
- **surface**: 0467
- **terrain**: 0439
- **tests**: 0021, 0025, 0032, 0037, 0049, 0063, 0070, 0080, 0137, 0149, 0173, 0212, 0223, 0285, 0290, 0371, 0378, 0409, 0436, 0450, 0471, 0490
- **theme**: 0301, 0341, 0342
- **tickets**: 0222, 0294, 0296, 0306, 0345, 0358, 0365, 0370, 0371, 0379, 0400, 0441, 0448
- **tooling**: 0022, 0143, 0173, 0193, 0196, 0197, 0198, 0366, 0390, 0391, 0392, 0400, 0411, 0412, 0418, 0437, 0441, 0442, 0474, 0475, 0477, 0510, 0512, 0517
- **tools**: 0220
- **transcript**: 0433
- **trees**: 0432, 0440, 0503
- **tripo**: 0484
- **ui**: 0011, 0113, 0115, 0116, 0148, 0156, 0162, 0165, 0184, 0191, 0195, 0209, 0213, 0224, 0225, 0226, 0227, 0246, 0250, 0276, 0277, 0302, 0319, 0341, 0342, 0344, 0347, 0381, 0393, 0435, 0438, 0480, 0483, 0486
- **variety**: 0331
- **verification**: 0417
- **verifier**: 0025
- **verify**: 0216, 0220, 0222, 0294, 0332, 0370
- **walls**: 0134, 0135, 0136, 0382, 0415, 0439, 0482, 0490, 0496, 0505
- **water**: 0033, 0050, 0108, 0171, 0414, 0494
- **ways**: 0330, 0497, 0504, 0506
- **windows**: 0433, 0435
