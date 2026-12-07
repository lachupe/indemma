# Architecture Decision Records

The user's lasting decisions on how the game, the bake and the work are built and judged, one record each, with
the user's words, the reason and what follows. A newer record overrides an older one; a superseded record stays
for its history. The standing summary is [current project decisions](../decisions/current-project-decisions.md).
Search: `grep -ril WORD docs/adr` or the tag list below.

## How to add an ADR

1. Take the number from the shared counter: `python3 tools/adr_index.py reserve "Title"` reserves the next number on origin for every
   machine and branch (refs/tickets/ADR.NNNN, the tickets' atomic counter) and prints the file to write, `docs/adr/NNNN-kebab-title.md`;
   copy [TEMPLATE.md](TEMPLATE.md) there. A reserved number is never handed out again, so take it when the record is written, not
   while drafting a maybe. Never pick "the next free" by hand (0157 was taken three times on 2026-11-28, 0169 and 0171 twice on
   2026-11-29). The gate fails when two ADR files share a number across origin/main and the branch (`tools/adr_index.py dupes`,
   tests/test_adr_index.py): renumber yours with a fresh reserve (file, this index, every reference).
2. Quote the user exactly (keep typos); never invent a quote, a date or a reason ("Why: not recorded").
3. Link long material by ticket id or repo path; never paste it, never name a home directory.
4. Never rewrite an accepted record: write a new one and set the old one's status to `superseded by NNNN`.
5. Add its line here, in the same commit, and the same landing as the change it records (its tags go on the line; the "By tag" lists are generated: `python3 tools/adr_index.py build`; `land.sh` and `land_package.sh` merge this file by themselves).

## Process, tests and landing

- [0006 — Pass on the user's ask in the user's words; never swap it for a proxy](0006-pass-on-the-users-ask.md) · accepted · process, map-edits
- [0015 — A single unseen room's look is decided from its words, not asked, and kept out of tests](0015-decide-single-room-choices.md) · accepted · process, tests, rooms
- [0019 — Remove a class of bug at its source; never fix one case at a time](0019-remove-bug-class-at-source.md) · accepted · process, architecture, bugs
- [0021 — Tests guard rules, not map state](0021-tests-guard-rules.md) · accepted · tests, process
- [0022 — No absolute paths in committed files; machine facts live in machine.conf](0022-no-absolute-paths.md) · accepted · tooling, process
- [0025 — The full verifier runs at night or when the user asks](0025-verifier-at-night-or-asked.md) · accepted · tests, verifier, process
- [0027 — After a landing, the user's own checkout is brought current](0027-users-checkout-current.md) · accepted · process, landing
- [0029 — Follow-up improvements to an accepted feature land without waiting for the user's look](0029-improvements-land-without-look.md) · accepted · process, acceptance
- [0030 — Ask the user in game terms; never by check ids, counts or bare ticket numbers](0030-explain-decisions-in-game-terms.md) · accepted · process, communication
- [0032 — A ratchet rises only by the user's word, never to land a package](0032-ratchets-rise-only-by-users-word.md) · accepted · tests, ratchets, process
- [0037 — Outdated, duplicate or drifted tests are removed, not repaired](0037-remove-outdated-tests.md) · accepted · tests, process
- [0049 — Write the code and delete the old paths first, then one check round](0049-code-first-one-check-round.md) · accepted · process, bake, tests
- [0057 — Docs and ticket-record branches land without tests](0057-docs-land-without-tests.md) · accepted · landing, docs, process
- [0063 — No ticket reaches the user's acceptance unchecked: a verifier judges its pictures](0063-verify-tickets-on-pictures.md) · accepted · acceptance, tests, process
- [0064 — A ticket is judged on the whole room, never only the side or line it names](0064-judge-the-whole-room.md) · accepted · acceptance, map-edits, process
- [0070 — Iterate a bake change on pictures; run the tests once the look is right](0070-pictures-then-tests.md) · accepted · process, bake, tests, pictures
- [0071 — No preview bakes on the land cover track; the package bakes](0071-no-preview-bakes-land-cover.md) · superseded by 0073 · process, bake
- [0073 — One topic per branch, baked about once, looked at, then tested and merged](0073-one-topic-baked-once.md) · superseded by 0080 · process, bake, landing
- [0080 — One gate, one bake: test the code before the bake, bake once, land that bake](0080-one-gate-one-bake.md) · accepted · process, bake, landing, tests
- [0094 — The knowledge repository holds knowledge, pictures of findings included](0094-knowledge-repo-holds-knowledge.md) · accepted · process, docs
- [0096 — mume3d-knowledge is the shareable base of game and lore studies; mume3d keeps its own docs and tickets](0096-knowledge-repo-is-the-shareable-study-base.md) · accepted · process, docs, repositories
- [0137 — Counting checks warn in a band and fail past it; rule checks stay hard](0137-counting-checks-warn-in-a-band.md) · superseded by 0149 · tests, landing, bake, process
- [0149 — Detector counts are report-only: a rise is analysed and filed as a ticket, never a landing failure](0149-detector-counts-are-report-only.md) · accepted · tests, landing, bake, process
- [0139 — Finish order: the five topics' features first, then bugs with their mapedits, mapedits last](0139-finish-order-features-then-bugs-then-mapedits.md) · accepted · process, landing
- [0140 — One builder: sessions only code and hand over; the coordinator merges and bakes, in batches](0140-one-builder-batched-bakes.md) · accepted · process, bake, landing
- [0141 — mume3d-knowledge stays private and whole; sharing is a separate extract repository](0141-knowledge-repo-stays-private-and-whole.md) · accepted · process, docs, repositories
- [0143 — The laptop thinks, the desktop calculates; the desktop coordinator carries the queue when the laptop is off](0143-laptop-thinks-desktop-calculates.md) · superseded by 0200 (landing part) · process, tooling
- [0160 — Fresh agents and models by job: own session for short context-bound jobs, Sonnet workers for briefed work, Opus or Fable for an outside view](0160-fresh-agents-and-models-by-job.md) · accepted · process, agents, skills
- [0161 — The request list is the one wish list and every model skill moves its row; the "built, not used" list is generated](0161-request-list-in-the-model-skills-usage-list-generated.md) · accepted · process, models, skills
- [0173 — GDScript is strictly typed: untyped and unsafe warnings are errors, rolled out folder by folder](0173-strict-gdscript-typing-unsafe-warnings-are-errors.md) · accepted · architecture, tooling, tests
- [0241 — The preflight probes the bake's input guards and side rules before the bake](0241-the-preflight-probes-the-bake-s-input-guards-and-side-rules-before-the.md) · accepted · landing, bake, process
- [0273 — A release bakes into its own folder; NEEDS BAKE has one answer, and a Godot-code change always bakes](0273-a-release-bakes-into-its-own-folder-needs-bake-has-one-answer-and-a-go.md) · accepted · bake, landing, process
- [0285 — A gate whose only reds are main's own passes a landing, and the landing names each one](0285-a-gate-whose-only-reds-are-main-s-own-passes-and-names-them.md) · accepted · landing, tests, process
- [0253 — Every session hands self-contained work to fresh sub-sessions, by a full brief and checked on return](0253-every-session-hands-self-contained-work-to-fresh-sub-sessions.md) · proposed · process, agents, skills

## Bake, data and map truth

- [0269 — Releases bake the Forward+ shaders on Vulkan; Windows is pinned to Vulkan](0269-releases-bake-forward-shaders-on-vulkan-windows-pinned-to-vulkan.md) · accepted · release, render, perf, start-up
- [0001 — Gags run in a small client-side C++ engine; MMapper's Log ranking stays for now](0001-gags-in-a-client-engine.md) · accepted (the user, 2026-10-15); the Gags superseded by 0156 · log, protocol, architecture
- [0002 — A space is a local frame with members and Portals, not an anchored room](0002-space-is-a-local-frame.md) · proposed (the user, 2026-10-21, FEAT.76 grilling); the design is FEAT.83. · spaces, layout, architecture
- [0008 — A room reading overrides Pandora and rule layouts; the user's hand corrections stand over both](0008-readings-override-pandora.md) · accepted · readings, layout, pandora
- [0009 — MMapper owns the integer grid and room graph; float layout lives in mume3d](0009-mmapper-owns-the-grid.md) · superseded by 0170 · architecture, layout, mmapper
- [0010 — Edits are reversible overlay entries with provenance; later layers win field by field](0010-edits-are-overlay-entries.md) · accepted · overlays, map-edits, architecture
- [0020 — The Pandora layer is applied and done; later hand moves win](0020-pandora-layer-applied-and-done.md) · accepted · pandora, layout, overlays, tests
- [0028 — Release bakes only for big changes, the nightly verifier, or on request](0028-release-bakes-only-for-big-changes.md) · superseded by 0051 · bake, landing, store
- [0034 — One MMapper version everywhere; delete the client's fallbacks for older MMappers](0034-one-mmapper-version.md) · accepted · mmapper, protocol, architecture
- [0041 — The bake decides and draws every side, once](0041-bake-decides-every-side.md) · accepted · bake, sides, architecture
- [0047 — Readings use all of a room's data together, across rooms; the room name is the strongest](0047-readings-use-all-room-data.md) · accepted · readings, data
- [0048 — Every bake-touching change is made to work in a preview bake before hand-over](0048-preview-bake-before-hand-over.md) · superseded by 0049 · bake, process, tests
- [0050 — Bake order: carve water first, shape entrance land on final terrain, lay pieces last](0050-bake-order-water-first.md) · accepted · bake, water, entrances, sides
- [0051 — Bake-touching changes are batched into one package with one bake](0051-batch-bakes-into-one-package.md) · accepted · bake, landing, process
- [0055 — Never drop read data or look words because nothing draws them yet](0055-never-drop-data.md) · accepted · data, readings, props
- [0060 — One room database as the source of every room input](0060-one-room-database.md) · proposed · data, readings, architecture
- [0118 — Pandora only seeds positions: nothing holds, masks, skips or tests against Pandora data](0118-pandora-only-seeds-positions.md) · accepted · pandora, layout, tests, readings
- [0119 — The relief reading is the land's height prior everywhere and always](0119-relief-reading-is-the-height-prior-everywhere.md) · accepted · heights, readings, land, pandora
- [0120 — Flags from MMapper are game facts: used as given, never inferred from or overridden by the text](0120-mmapper-flags-are-game-facts.md) · accepted · mmapper, readings, data
- [0121 — MUME parsing and multi-step command handling live in MMapper; the client stays a renderer](0121-mume-parsing-and-commands-live-in-mmapper.md) · accepted · mmapper, protocol, architecture
- [0122 — Any MUME reply may be cut by the pager; every multi-line reader handles it](0122-every-mume-reply-may-be-paged.md) · accepted · mmapper, protocol
- [0123 — Affects are tracked from their up, down and refresh messages; no invented durations](0123-affects-tracked-from-their-messages.md) · accepted · mmapper, protocol, hud
- [0169 — The client keys rooms by MUME's server id; MMapper's map sync is not trusted](0169-client-keys-rooms-by-mume-server-id-mmapper-map-sync-not-trusted.md) · accepted · mmapper, protocol, architecture
- [0170 — MMapper becomes a headless core library inside the game; mume3d owns the map and rooms are keyed by MUME's server id](0170-mmapper-core-embedded-as-a-library-mume3d-owns-the-map.md) · accepted · mmapper, protocol, architecture
- [0172 — One link, two transports: run.sh talks to a separate MMapper, run_core.sh to the core built in; no silent fallback](0172-one-link-two-transports-run-sh-websocket-run-core-sh-embedded.md) · accepted · mmapper, protocol, architecture
- [0175 — The client never writes tracked data; play knowledge arrives as reviewed updates](0175-the-client-never-writes-tracked-data-play-knowledge-arrives-as-reviewed-updates.md) · accepted · data, architecture, protocol
- [0176 — Position sync: MUME's id decides; without one the core's sync places the body, jumping to the best guess](0176-position-sync-id-decides-jump-to-best-guess-cap-50.md) · accepted · mmapper, protocol, architecture
- [0177 — A release is a set of versioned packs listed in one manifest; a pack owns files, and only the engine is per platform](0177-a-release-is-versioned-packs-one-manifest-files-not-folders.md) · accepted · release, architecture, tooling
- [0178 — Releases are built for Linux and Windows first, on arch, unsigned, for friends and testers; macOS later](0178-release-builds-linux-and-windows-first-on-arch-unsigned-macos-later.md) · accepted; the Qt6Core.dll line superseded by 0189 · release, native, tooling
- [0179 — Updated packs live in the player's data folder; the installed game is never written, and a new engine is a new download](0179-updated-packs-live-in-user-data-the-install-is-never-written.md) · accepted; narrowed by 0207 for launcher installs · release, architecture
- [0181 — The EmacEArt town pack lives in the private store and ships only inside the game](0181-emaceart-lives-in-the-private-store-shipped-inside-the-game-only.md) · accepted · release, assets, store
- [0182 — Release native libraries are built in an Ubuntu 22.04 container, with Qt Core linked in statically](0182-release-native-libraries-built-in-ubuntu-22-04-with-qt-core-static.md) · accepted · release, native, tooling
- [0189 — The Windows release ships no Qt or MinGW runtime DLL; Qt Core is linked into mume_core.dll](0189-windows-release-ships-no-qt-or-mingw-runtime-dll-qt-core-is-linked-int.md) · accepted · release, native, tooling
- [0183 — No build writes the checkout; every file a run makes lives in the user folder](0183-no-build-writes-the-checkout-every-file-a-run-makes-lives-in-the-user-folder.md) · accepted · release, architecture
- [0186 — Dwarven halls take their floor, pillars and ceiling by the kind of hall, from their words](0186-dwarven-halls-take-floors-pillars-and-ceilings-by-hall-kind.md) · accepted · rooms, floors, ceilings, dwarven
- [0188 — mume3d-libs holds the MMapper libraries; the core's Godot wrapper is mumecore_godot](0188-mume3d-libs-holds-the-mmapper-libraries-the-core-s-godot-wrapper-is-mu.md) · accepted · mmapper, native, repositories
- [0190 — One hall has one floor and one ceiling; a painted ceiling is a smooth vault between stone ribs](0190-one-hall-has-one-floor-and-one-ceiling-a-painted-ceiling-is-a-smooth-v.md) · accepted · rooms, floors, ceilings, dwarven
- [0192 — The project is named Indemma](0192-the-project-is-named-indemma.md) · accepted · project, naming
- [0193 — The store splits into a library and a release store, flagged by code paths; releases are one base plus one delta](0193-the-store-splits-into-a-library-and-a-release-store-flagged-by-code-pa.md) · accepted · store, release, tooling
- [0196 — Play and test checkouts hold only the release set, a list in git; a used file missing from it fails the gate](0196-play-and-test-checkouts-hold-only-the-release-set-a-list-in-git-a-used.md) · accepted · store, release, tooling
- [0197 — One asset lifecycle command over the existing records: find, request, install, add, reserve, retire, release](0197-one-asset-lifecycle-command-over-the-existing-records-find-request-ins.md) · accepted · store, release, tooling, models
- [0198 — The open release assets go to a public repository, closed packs to a private one, the library stays private](0198-the-open-release-assets-go-to-a-public-repository-closed-packs-to-a-pr.md) · accepted · store, release, tooling
- [0199 — Indemma stays under MUME: no store listing such as Steam; updates come from our own R2](0199-indemma-stays-under-mume-no-store-listing-such-as-steam-updates-come-f.md) · accepted · release, distribution
- [0200 — One coordinator session leads and lands; either machine can host it](0200-one-coordinator-session-leads-and-lands-either-machine-can-host-it.md) · accepted · process, landing
- [0201 — A yes the user gave, passed on by another session of theirs, counts](0201-a-yes-the-user-gave-passed-on-by-another-session-of-theirs-counts.md) · accepted · process, channel
- [0202 — A reading and a hand layout that disagree go to the user](0202-a-reading-and-a-hand-layout-that-disagree-go-to-the-user.md) · accepted · readings, layout
- [0203 — Outdoor up/down rooms that are truly stacked may sit on a storey](0203-outdoor-up-down-rooms-that-are-truly-stacked-may-sit-on-a-storey.md) · accepted · heights, layout
- [0204 — Study results that touch only docs or unread files land directly as text](0204-study-results-that-touch-only-docs-or-unread-files-land-directly-as-te.md) · accepted · process, studies
- [0206 — The Fable adviser role of ADR 0160 stands; an older "no Fable" note is void](0206-the-fable-adviser-role-of-adr-0160-stands.md) · accepted · process, agents
- [0207 — The launcher writes the install folder; its manifests are signed](0207-the-launcher-writes-the-install-folder.md) · accepted · release, architecture, security
- [0209 — The logo screen stays until a character is in; online Play waits until the world can run](0209-the-logo-screen-stays-until-a-character-is-in-online-play-waits-until.md) · accepted · start-up, release, ui, launcher
- [0217 — Releases come from the release branch and v tags; main builds nothing](0217-releases-come-from-the-release-branch-and-v-tags-main-builds-nothing.md) · accepted · release, tooling
- [0282 — A quick-fix release may skip the map tier](0282-a-quick-fix-release-may-skip-the-map-tier.md) · accepted · release, tooling
- [0283 — Before 1.0 a release that adds a platform is a new base](0283-before-1-0-a-release-that-adds-a-platform-is-a-new-base.md) · accepted · release
- [0284 — A release is built once; each platform adds only its engine](0284-a-release-is-built-once-each-platform-adds-only-its-engine.md) · accepted · release, tooling
- [0239 — The bake builds only what a change reaches, kept by everything it reads](0239-the-bake-builds-only-what-a-change-reaches-kept-by-everything-it-reads.md) · accepted · bake, architecture, process
- [0242 — A start proven warm by its stamp does not hold the world for the shader warm-up](0242-a-start-proven-warm-by-its-stamp-does-not-hold-the-world-for-the-shade.md) · accepted · start-up, render, perf
- [0243 — A first start waits for the shipped kinds and its first view; kinds from earlier play compile after the view](0243-a-first-start-waits-for-the-shipped-kinds-and-its-first-view-kinds-fro.md) · accepted · start-up, render, perf
- [0244 — The room cache's budget is what is left of the game's share, not a share of its own](0244-the-room-cache-s-budget-is-what-is-left-of-the-game-s-share-not-a-shar.md) · accepted · memory, perf, streaming
- [0251 — Smoothness is judged by how long a frame holds the main thread, under about 15 ms; the C++ client engine waits](0251-smoothness-is-judged-by-how-long-a-frame-holds-the-main-thread-under-a.md) · accepted · perf, input
- [0255 — A room is keyed by its server id, else its MMapper id; never by the map file's hash or the room's words](0255-a-room-is-keyed-by-its-server-id-else-its-mmapper-id-never-by-the-map-hash.md) · accepted · overlays, keys, mmapper, architecture
- [0256 — Bake results live in a local piece store; inputs stay text in git](0256-bake-results-live-in-a-local-piece-store-inputs-stay-text-in-git.md) · accepted · bake, architecture, store, release
- [0257 — Edges are pieces of the store; edges.json.gz has one writer, a Python exporter; the rooms mode and its merge are deleted](0257-edges-are-pieces-of-the-store-edges-json-gz-has-one-writer-a-python-ex.md) · accepted · bake, architecture, store, edges
- [0260 — A height leaves its solve on a 1/1024 grid, and an edit stops spreading where its change falls under that threshold](0260-a-height-leaves-its-solve-on-a-1-1024-grid-and-an-edit-stops-spreading.md) · accepted · bake, heights, solver, store, architecture
- [0261 — Land tiles are 8 cells with 4 of overlap, blended by smooth wandering weights; the land leaves them as blocks on the 1/1024 grid](0261-land-tiles-are-8-cells-with-4-of-overlap-blended-by-smooth-wandering-w.md) · accepted · bake, land, surface, store
- [0265 — The map is our own text seed in git; MMapper's export is an import into it](0265-the-map-is-our-own-text-seed-in-git-mmapper-s-export-is-an-import-into.md) · accepted · map, mmapper, bake, architecture, store
- [0262 — World pack files the game reads are Godot binary twins](0262-world-pack-files-the-game-reads-are-godot-binary-twins.md) · accepted · bake, release, store, perf, architecture
- [0278 — The macOS release runs the shared packs on an unbundled universal engine; the CI Mac signs the launcher app ad hoc](0278-the-macos-release-runs-the-shared-packs-on-an-unbundled-universal-engi.md) · accepted · release, launcher, native, tooling

## Land, layout and sides

- [0180 — A village on a slope steps with the land: each house at the hill's height under it](0180-a-village-on-a-slope-steps-with-the-land-each-house-at-the-hill-s-heig.md) · accepted · miniatures, layout, land, bake, heights
- [0174 — Rivendell gets a house look of its own: white tile roofs, dark wood on pavilions, white stone and pale wood walls](0174-rivendell-house-kit-white-tile-roofs-and-pale-wood.md) · accepted · cities, roofs, kits, culture, elven
- [0004 — Where the Pandora map has the rooms, follow its layout](0004-follow-pandora-layout.md) · superseded by 0020 · layout, pandora, mountains
- [0005 — Pandora's z is only an order between rooms; heights come from heightmaps and descriptions](0005-pandora-z-is-an-order.md) · accepted · heights, pandora, land
- [0014 — Exit directions are hard constraints in every layout](0014-exit-directions-are-hard.md) · accepted · layout, exits, directions
- [0017 — One baked height field; every consumer reads one ground height](0017-one-baked-height-field.md) · accepted · heights, land, bake, architecture
- [0018 — Raise or lower an outdoor room by land or hand elevation, never by a storey](0018-no-storeys-for-outdoor-heights.md) · superseded by 0203 · heights, layout, land
- [0033 — Where water stands far above its land, lower the water; never raise banks into aqueducts](0033-drop-rivers-not-raise-banks.md) · accepted · water, land, bake
- [0035 — A closed side is shaped as natural land by the bake, not as a row of boulders](0035-closed-sides-are-natural-land.md) · accepted · sides, land, bake
- [0045 — Layered places follow the exits: the layer one level below, visible, with diagonal connectors](0045-layered-places-follow-exits.md) · accepted · layout, map-edits, exits
- [0052 — Exits alone decide where one can go; readings only shape how a boundary looks](0052-exits-decide-passage.md) · accepted · exits, sides, land, readings
- [0053 — The land's shape follows passability: exits walkable, closed sides between different land abrupt](0053-land-follows-passability.md) · accepted · land, hills, heights, exits
- [0054 — Crevices and abrupt drops stay sharp, outside the smoothing; ridges have break lines](0054-abrupt-drops-stay-sharp.md) · accepted · land, canyons, mountains
- [0061 — A blocker the words name draws as itself, never as a hill or rock face](0061-named-blockers-draw-as-themselves.md) · accepted · sides, land, hills, readings
- [0097 — Every exit drawn as an arrow is a defect to fix; the arrow count is the layout's measure](0097-every-arrow-is-a-defect-to-fix.md) · accepted · layout, exits, miniatures
- [0098 — A way up between rooms not stacked is one narrow stair in the lower room; the upper room only an arrow](0098-one-narrow-stair-in-the-lower-room.md) · accepted · exits, layout, directions
- [0102 — Where rooms can sit a level apart, a cliff drop separates them, not a boulder wall](0102-cliff-drop-over-boulder-wall.md) · accepted · sides, land, mountains
- [0103 — A special place stands where the height readings put it; its bed never drops to the foot of its ways](0103-gem-stands-where-height-readings-put-it.md) · accepted · special-places, heights, readings
- [0108 — The room under a bridge is drawn under its deck, at the river's level, with the water running through](0108-room-under-a-bridge-drawn-under-its-deck.md) · accepted · water, layout, rooms
- [0109 — Every room of a city is drawn inside the city, never across water or alone in a field](0109-every-city-room-drawn-inside-the-city.md) · accepted · cities, layout, instances
- [0110 — A village is one space with at most one nested space, never split into several places](0110-a-village-is-one-space.md) · accepted · layout, miniatures, instances, spaces
- [0130 — Special side looks come from an explicit hand list; every other room keeps its walls](0130-special-sides-from-an-explicit-hand-list.md) · accepted · sides, readings, overlays
- [0168 — A crest's or canyon's member keeps the floor the ridge leaves it](0168-a-crest-or-canyon-member-keeps-the-floor-the-ridge-leaves-it.md) · accepted · land, canyons, bake, heights
- [0187 — A moved room leaves no trace at its old cell](0187-a-moved-room-leaves-no-trace-at-its-old-cell.md) · accepted · layout, land, miniatures, map-edits
- [0234 — One owner a stretch of a side, decided before laying; a miniature or instance behind a stretch always owns it](0234-one-owner-a-stretch-decided-before-laying.md) · accepted · bake, sides, walls, miniatures
- [0286 — The bake owns a world footprint's level; it is read where rooms meet it, never a mean across a face](0286-the-bake-owns-a-world-footprint-s-level.md) · accepted · bake, land, spaces

## Ground, cover and roads

- [0213 — One line engine: every MUME line is recognised, ruled and routed once, in indemma-libs](0213-one-line-engine-recognise-the-player-s-rules-destinations.md) · accepted · log, ui, input, architecture, audio
- [0214 — Client language takes tt++ syntax and Mudlet's rule shape](0214-client-language-takes-tt-syntax-and-mudlet-s-rule-shape.md) · accepted · input, ui, log
- [0065 — Land cover comes from the readings; no seasons but snow; plants as patches](0065-land-cover-from-readings.md) · accepted · land-cover, readings, art
- [0066 — Grounds blend in bands at the room edges](0066-ground-blend-edge-bands.md) · superseded by 0067 · land-cover, ground
- [0067 — Grounds blend radially from room centres over a regional ground; fields keep strict borders](0067-ground-blends-radially.md) · accepted · land-cover, ground, art
- [0068 — The active area round the figure is not bald](0068-active-area-not-bald.md) · accepted · land-cover, camera, dial
- [0072 — One placer for cover and trees; every installation carries an amount from its words](0072-one-placer-amount-from-words.md) · accepted · land-cover, props, placement
- [0074 — Dwarven floors: regular big squares for grand halls, an ashlar mix for lesser towns](0074-dwarven-floors-grand-and-common.md) · accepted · floors, culture, dwarves, art
- [0076 — Old country roads use round fieldstones; cut flagstones stay for places that ask](0076-round-fieldstone-country-roads.md) · accepted · roads, land-cover, art
- [0211 — A room's words outrank its name for land and growth](0211-a-room-s-words-outrank-its-name-for-land-and-growth.md) · accepted · land-cover, readings, growth
- [0212 — A fact the player sees has one writer; the registry names it](0212-a-fact-the-player-sees-has-one-writer-the-registry-names-it.md) · accepted · architecture, bake, tests, process
- [0215 — A building is drawn as large as its plot and its people allow; far off it shrinks as the trees do](0215-a-building-is-drawn-as-large-as-its-plot-and-its-people-allow.md) · accepted · houses, models, distance, folk
- [0216 — A hand-chosen model is never dropped by a rule; the seat moves it, only a hand drops it](0216-a-hand-chosen-model-is-never-dropped-by-a-rule.md) · accepted · houses, models, bake, verify
- [0220 — No addons in what the game runs or ships; a tool that helps debug or test may be added](0220-addons-only-for-debugging-and-testing.md) · accepted · tools, verify, release
- [0221 — A delta carries each changed pack as unpacking instructions; the launcher rebuilds the pack](0221-a-delta-carries-each-changed-pack-as-unpacking-instructions-the-launch.md) · accepted · release, launcher

## Places: entrances, instances, caves and doors

- [0185 — A way up in a cave opens the rock ceiling over its footprint](0185-a-way-up-in-a-cave-opens-the-rock-ceiling-over-its-footprint.md) · accepted · caves, bake, ways
- [0171 — Rivendell is shaped from the lore: the trial valley model retired, a deep gorge with falls, parts first, the instance kept](0171-rivendell-valley-from-the-lore-parts-first-instance-kept.md) · accepted · cities, icons, water, land, instances, special-places
- [0167 — Bree sits at the foot of a gentle Bree-hill with a steep back, ringed by its dike and hedge](0167-bree-on-its-hill-gentle-town-side-steep-back-dike-and-hedge.md) · accepted · cities, icons, land, instances
- [0013 — Death-trap entrances are drawn as warnings; death-trap rooms are omitted](0013-deathtraps-warn-and-omit.md) · superseded by 0081 · deathtraps, rooms
- [0023 — Prefer an Instance; a Miniature only where two or three rooms must fit one cell](0023-prefer-instance-over-miniature.md) · accepted · instances, miniatures, layout
- [0036 — A city's walls, gates and entrances are drawn by the city itself](0036-city-draws-its-own-walls.md) · accepted · cities, sides, special-places
- [0038 — An archway is drawn wherever it is named; a freestanding one gets a wall added](0038-archway-whenever-named.md) · accepted · doors, openings, entrances
- [0039 — A secret door stays concealed-looking; secret and hidden are one thing](0039-secret-doors-stay-concealed.md) · accepted · doors, secrets, discovery
- [0040 — A cave way on flat ground is a hole with a rocky rim](0040-cave-way-rimmed-hole.md) · superseded by 0043 · caves, entrances
- [0042 — The bake decides how a door looks; the game decides only its state](0042-bake-decides-door-look.md) · accepted · doors, bake, architecture
- [0043 — A cave mouth is a cliff, hill or under-rock opening facing its exit; the stone-ring funnel is an exception](0043-cave-mouth-faces-its-exit.md) · accepted · caves, entrances, land
- [0044 — Every underground place is an Instance; prefer Instances over Miniatures; one-way exits keep their look](0044-underground-places-are-instances.md) · accepted · instances, miniatures, exits
- [0046 — Instance entrances are first-class: research each one and let the bake embed it in the world](0046-instances-are-first-class.md) · accepted · instances, entrances, bake
- [0059 — Hidden culverts and burrows may be crawl-size](0059-crawl-size-culverts.md) · accepted · entrances, instances
- [0079 — Building doors are modelled shut and cut into real leaves; leaves swing outward](0079-building-doors-shut-leaves-outward.md) · accepted · doors, models, houses
- [0081 — A death-trap fall is a drop into a cavern; no death trap gets a red plate, city texture or road](0081-deathtrap-hard-override.md) · accepted · deathtraps, rooms, land
- [0082 — A gate in a mountainside is an entrance with a prominent leaf, not a generated rock block](0082-mountain-gates-are-entrances.md) · accepted · entrances, special-places, models, doors
- [0083 — Cave structure hints become the shell's shape; no archway objects in caves](0083-cave-hints-become-shape.md) · accepted · caves, doors, special-places
- [0084 — The Ancient Broken Road caves wait for a study and a new layout before the cave shell](0084-abr-caves-wait-for-study.md) · superseded by 0095 · caves, layout
- [0087 — The Blue Mountains mines stay a separate instance and get no work](0087-blue-mountains-mines-left-alone.md) · accepted · blue-mountains, instances
- [0091 — A grown cavern keeps its formation density: the count scales with its area, each piece at normal size](0091-formations-scale-with-grown-cavern.md) · accepted · caves, scale, props
- [0093 — A room that is a landmark building is drawn inside that building's own model](0093-summit-room-inside-its-landmark-model.md) · accepted · special-places, models, instances
- [0095 — The Ancient Broken Road caves keep their instance layouts and join the cave shell; orc and carved kits are cave rock](0095-abr-caves-keep-their-layout-in-the-shell.md) · accepted · caves, layout, kits
- [0099 — A place hidden behind a waterfall is an instance seen only from inside; outside, only the falling water](0099-place-behind-a-waterfall-seen-only-from-inside.md) · accepted · instances, water, entrances
- [0100 — Every way in is seated by a fixed ladder: the neighbour's hill or cliff, else raised ground, last a small rock](0100-entrances-seated-by-a-fixed-ladder.md) · accepted · entrances, instances, land, bake
- [0101 — An entrance stays modest; the land behind it grows just enough to hold it](0101-modest-entrance-enough-land.md) · accepted · entrances, instances, land
- [0105 — A room with a special model or icon handles all its sides; no seating slab, no kit walls in front](0105-special-room-owns-all-its-sides.md) · accepted · sides, special-places, models, cities
- [0127 — Every building has its own walls; every town, village and camp has one outer ring](0127-every-building-walled-every-town-ringed.md) · accepted · walls, cities, sides, miniatures
- [0129 — Special places get models by combined prominence; HIDDEN outside doors stay hidden in the model](0129-special-places-ranked-by-combined-prominence.md) · accepted · special-places, models, doors
- [0131 — Read both rooms' words and the door name before drawing a way in](0131-read-both-rooms-and-the-door-before-a-way-in.md) · accepted · entrances, instances, readings, doors
- [0132 — The cave-mouth seat limits stay hard; the seat choice inside them is graded; water mouths are always drawn](0132-mouth-seat-limits-hard-choice-graded.md) · accepted · entrances, caves, bake, tests
- [0136 — A room named as a cave is cave rock, whatever built kit it wears](0136-cave-named-rooms-are-rock.md) · accepted · caves, walls, bake
- [0150 — Moria's built rooms keep the dwarven kit; only natural caves are rock](0150-moria-built-rooms-keep-the-dwarven-kit.md) · accepted · caves, culture, dwarves, kits, bake
- [0138 — A room added inside an instance or legend home joins that home](0138-new-rooms-join-their-home.md) · accepted · instances, spaces, map-edits, layout
- [0142 — A fall death-trap room is not drawn: a cleft in the land and a skull post at the lip](0142-fall-death-traps-are-not-drawn.md) · accepted · deathtraps, caves, rooms, land
- [0144 — A found place's family follows its words: dens, graves, perches and patches are no houses](0144-found-family-follows-its-words.md) · accepted · spaces, rooms, land
- [0145 — A secret gate its room's words describe openly is drawn before it is found; the way opens only after](0145-an-openly-described-secret-gate-shows-before-it-is-found.md) · accepted · doors, secrets, discovery
- [0146 — A house's socket is the land levelled under the model, in the land's own surface](0146-a-house-socket-is-the-land-levelled-under-the-model.md) · accepted · houses, models
- [0147 — The ruins west of Fornost are an instance with the Old Castle inside; ruined Numenorean walls everywhere](0147-western-fornost-ruins-are-an-instance-of-ruined-numenorean-walls.md) · accepted · instances, miniatures, spaces, walls, culture, entrances
- [0155 — Fornost's Old Castle stands on its own hill west of the town, not inside it](0155-old-castle-of-fornost-on-its-own-hill-not-in-the-town.md) · accepted · special-places, models, instances, walls, entrances, land
- [0158 — An icon between two rooms stays out of their middle thirds](0158-an-icon-between-two-rooms-keeps-out-of-their-middles.md) · accepted · entrances, instances, icons
- [0154 — City icons are done in order: Fornost, Tharbad, Bree, Rivendell](0154-city-icons-order-fornost-tharbad-bree-rivendell.md) · accepted · cities, instances, entrances, process
- [0228 — A climbed way stands against something; a bridge's way down is a ladder beside the deck](0228-a-climbed-way-stands-against-something-a-bridge-s-way-down-is-a-ladder.md) · accepted; amended 2026-12-04 (tree decks) · ways, bridges, layout, bake
- [0247 — A way down in the land is seen through a real hole cut in the land; no painted opening](0247-a-way-down-in-the-land-is-seen-through-a-real-hole-cut-in-the-land-no.md) · accepted · ways, land, caves
- [0249 — A cave way under a bridge is a dark opening in the abutment](0249-a-cave-way-under-a-bridge-is-a-dark-opening-in-the-abutment.md) · accepted · caves, entrances, water, bridges

## Models, houses and kits

- [0007 — The Mannish wall kit is wired to Bree only](0007-mannish-kit-bree-only.md) · superseded by 0056 · kits, culture, walls
- [0024 — Raw model sources, rejects and big files live in keep/, never in the store](0024-raw-sources-in-keep.md) · accepted · models, store, assets
- [0151 — A model named by hand for a room is drawn as told; the land is shaped to fit it](0151-a-hand-model-row-is-authoritative.md) · accepted · models, placement, land, bake
- [0152 — An installed model that stands in no room is reported, not a landing block; no per-model credits](0152-an-unplaced-installed-model-is-reported-not-blocking.md) · accepted · models, assets, landing, process
- [0153 — The raw Meshy sources get a backup, not a second copy on the laptop](0153-raw-meshy-sources-are-backed-up-not-copied-to-the-laptop.md) · accepted · models, assets, store, meshy
- [0026 — Model and API spending needs the user's yes; first rounds are schematic](0026-model-spend-needs-users-yes.md) · accepted · models, meshy, spending
- [0056 — A room with a strong sign of its builders gets that people's wall kit](0056-strong-origin-proper-kit.md) · accepted · kits, culture, walls
- [0058 — Check the models already made before ordering new ones](0058-reuse-existing-models-first.md) · accepted · models, meshy, spending
- [0062 — An outdoor house is a model on a flat socket, with its inside apart](0062-house-model-on-socket.md) · accepted · houses, models, land
- [0077 — Model prompts ask for stylised, richly detailed hand-painted art, never low-poly](0077-detailed-hand-painted-models.md) · accepted · models, art, meshy
- [0078 — Triangle caps follow a model's complexity; never decimate, regenerate instead](0078-triangle-caps-by-complexity.md) · accepted · models, meshy, performance
- [0085 — Every free-standing building is an outside model plus a separate inside, sized by its kind](0085-free-standing-building-model-plus-inside.md) · accepted · houses, models, instances
- [0086 — Shire buildings follow Shire culture; open-world buildings get models, not kit walls](0086-shire-houses-follow-shire-culture.md) · accepted · houses, culture, walls
- [0088 — Large open-world models are built from separate parts; the part the player faces gets the most quality](0088-open-world-models-from-parts.md) · accepted · models, special-places, meshy
- [0104 — One complex keeps one wall dressing; a room switches only on strong evidence](0104-one-wall-dressing-per-complex.md) · accepted · kits, walls, culture, blue-mountains
- [0111 — An existing model that only fits after rescaling counts as new; a retexture fit needs a yes](0111-a-model-needing-rescale-counts-as-new.md) · accepted · models, meshy, spending
- [0112 — Tripo makes beasts, super mobs and every animal that must move; ordinary bipeds stay off it](0112-tripo-for-beasts-super-mobs-and-moving-animals.md) · accepted · models, tripo, spending, figures
- [0126 — Hobbit looks need the Shire region, never a word like "hole"; elven places get no mannish huts](0126-hobbit-looks-need-the-shire.md) · accepted · houses, culture
- [0128 — No small cottage pieces in cities; more houses means models sized for our rooms](0128-no-small-cottages-in-cities.md) · accepted · cities, houses, models
- [0133 — Model variety is stable per place: chosen by fit, room words and a hash of the room, never at random](0133-model-variety-stable-per-place.md) · accepted · models, props, placement
- [0134 — An open-world building is a model on a level socket, never kit walls on the land](0134-open-world-houses-are-models-on-sockets.md) · accepted · houses, walls, models
- [0135 — A settlement's own side on the open land is a row of houses, its words' course, or open; never a kit wall](0135-town-side-on-open-land-is-houses-not-kit.md) · accepted · walls, sides, houses, cities
- [0163 — A house stands outside its doorway; inside its room only against the wall, clear of the core](0163-house-fronts-stand-outside.md) · accepted · houses, placement
- [0208 — The Kenney and Quaternius kits are retired; their seven animals stay only as clip sources](0208-the-kenney-and-quaternius-kits-are-retired-their-seven-animals-stay-on.md) · accepted · models, kits, animation, assets
- [0210 — Hand items are exact and never dropped; wall lights and banners by a wall-bay rule](0210-hand-items-are-exact-and-never-dropped.md) · accepted · props, placement, hand
- [0218 — A proven cave is dressed as a cave, in a stone-cutting complex as cut rock; no share limit](0218-a-proven-cave-is-dressed-as-a-cave-in-a-stone-cutting-complex-as-cut-r.md) · accepted · kits, walls, caves, blue-mountains, tests
- [0222 — A ticket that changes only tests or tools closes on its evidence, not on the acceptance page](0222-a-ticket-that-changes-only-tests-or-tools-closes-on-its-evidence.md) · accepted · verify, tickets
- [0223 — No message from outside can break the engine, the game or the renderer](0223-no-message-from-outside-can-break-the-engine-the-game-or-the-renderer.md) · accepted · network, client, protocol, tests
- [0229 — In a place that states its walls, a hall keeps the kit and a passage or mine is cut rock](0229-in-a-place-that-states-its-walls-a-hall-keeps-the-kit-and-a-passage-or.md) · accepted · kits, walls, caves
- [0231 — One owner decides which people built a room (place.people)](0231-one-owner-decides-which-people-built-a-room-place-people.md) · accepted · houses, culture, bake, models, facts
- [0232 — A rule's model lives in the census layer, under the hand](0232-a-rule-s-model-lives-in-the-census-layer-under-the-hand.md) · accepted · houses, models, hand, overlays
- [0254 — A model made for a mob is bound to it exactly; nothing unused ships](0254-a-model-made-for-a-mob-is-bound-to-it-exactly-nothing-unused-ships.md) · accepted · models, assets, release, store

## Look, view and interface

- [0270 — The render scale follows the main view's GPU time, in the menu's steps, floor 50 %](0270-the-render-scale-follows-the-main-view-s-gpu-time.md) · accepted · perf, rendering
- [0272 — UI logic stays code and data; players get event rules later; sounds start from typed events and the #audio command](0272-ui-logic-stays-code-and-data-players-get-event-rules-later-sounds-star.md) · accepted · architecture, audio, client, input
- [0250 — Bug tickets carry engine errors and system information; change requests do not](0250-bug-tickets-carry-engine-errors-and-system-information-change-requests.md) · accepted · privacy, ui
- [0224 — Windows' type is one step over the HUD's, and list rows are at the controls' size](0224-windows-type-one-step-over-the-hud.md) · accepted · ui, hud
- [0225 — One UI scale setting; Auto grows half as fast as the window](0225-one-ui-scale-setting-auto-grows-half-as-fast.md) · accepted · ui, hud
- [0226 — Tooltips in play name things; they never explain](0226-tooltips-name-never-explain.md) · accepted; amended 2026-12-03 (game-information hovers explain) · ui, hud
- [0227 — One highlight for everything pressable; the character list's columns; the loading bar is one line](0227-one-highlight-character-list-columns-one-loading-line.md) · accepted · ui, hud
- [0003 — Nature has no straight lines; the land itself is the cliff](0003-no-straight-lines-in-nature.md) · accepted · art, land, sides
- [0011 — Discovery hides everything not yet discovered](0011-discovery-hides-undiscovered.md) · accepted · discovery, ui
- [0012 — Muted, earthy Tolkien art that keeps the map readable](0012-muted-tolkien-art.md) · accepted · art
- [0016 — No window or dialog covers the room info panel](0016-room-info-panel-never-covered.md) · superseded by 0235 · ui, hud
- [0031 — Mobile on integrated GPUs, Forward+ on discrete; Compatibility is a fallback, not a target](0031-renderer-by-gpu.md) · accepted · rendering, performance
- [0258 — Shadow cascades are a graphics setting; the perf tours run 2](0258-shadow-cascades-are-a-graphics-setting.md) · accepted · perf, rendering
- [0259 — A ruin with a chosen model stands it](0259-a-ruin-with-a-chosen-model-stands-it.md) · accepted · houses, models, roofs
- [0069 — A landscape camera and a distance dial, measured from the figure](0069-landscape-camera-and-distance-dial.md) · accepted · camera, scale, dial, rendering
- [0075 — References come from Tolkien's text, the Jackson films, fan art and games; never Rings of Power](0075-tolkien-sources-not-rings-of-power.md) · accepted · art, references
- [0089 — Great halls and caverns get bigger rooms first; a scaled play zone is the fallback](0089-bigger-rooms-before-play-scale.md) · accepted · scale, caves, blue-mountains, layout
- [0090 — The default figure is a playable-race model](0090-default-figure-playable-race.md) · accepted · figures, models
- [0092 — A model turns see-through only while it really covers the figure](0092-model-fades-only-when-it-covers-the-figure.md) · accepted · rendering, camera, models
- [0106 — An area coat (ice, frost, snow) covers lightly and is graded over the whole area](0106-area-coats-cover-lightly-across-the-area.md) · accepted · art, caves, rendering
- [0107 — Wall art takes its walls, size, medium and culture from the room's words; no size cap](0107-wall-art-follows-the-room-words.md) · accepted · props, readings, art
- [0113 — Everyone in the room stands in front of the player; nothing is placed or told relative to the player's back](0113-everyone-in-the-room-in-front-of-the-player.md) · accepted · figures, camera, ui
- [0114 — Atmosphere eases off as the camera pulls back; it never costs the user the map](0114-atmosphere-eases-off-as-the-camera-pulls-back.md) · accepted · rendering, camera, art
- [0115 — No extra tooltips in play mode; explanations belong in the editor](0115-no-extra-tooltips-in-play-mode.md) · accepted; superseded in part by 0226 · ui, hud
- [0116 — Text in the 3D scene stays small, constant on screen and short, and fades when far](0116-screen-text-small-constant-short.md) · accepted · ui, hud, rendering
- [0117 — Letter keys are for play; camera, view and interface functions go in menus](0117-letter-keys-are-for-play.md) · accepted · ui, hud
- [0124 — Lore texts stop before The Hobbit (T.A. 2941)](0124-lore-texts-stop-before-the-hobbit.md) · accepted · references, lore
- [0125 — Sunrise and sunset messages matter by the player's race](0125-sun-messages-rank-by-race.md) · accepted · log, hud
- [0148 — Every input is a binding to a command; there is no key table](0148-every-input-is-a-binding-to-a-command.md) · accepted · ui, input
- [0156 — An #action may send to MUME; the Gags are #gag actions](0156-an-action-may-send-to-mume.md) · accepted · ui, input, log
- [0157 — A great hall gets its size from bigger rooms; scaled figures only as a last resort](0157-size-a-great-hall-by-its-rooms-never-scaled-figures-first.md) · accepted · scale, blue-mountains, caves, layout
- [0159 — Config layers: a shipped core, include files (the user's `aza`, packs), the character's file last](0159-config-layers-shipped-core-include-files-character.md) · accepted · ui, input
- [0162 — Read-only game data lives under `$gmcp.` (what the game sends) and `$map.` (the local map); a door's word follows a Discovery setting](0162-read-only-game-data-gmcp-and-map-roots-door-word-by-discovery.md) · accepted; `#door` superseded by 0164 · input, ui, doors, discovery, protocol
- [0164 — Door lines are plain lines over `$map.door` and `$door`; no `#door` command, and a door line is never refused](0164-doors-by-variable-no-door-command-never-refused.md) · accepted · input, doors, discovery
- [0165 — Menu cleanup: the rules files live in the Keys and aliases footer; Load map XML and Save the mob database leave the menu as commands](0165-menu-cleanup-rules-in-keys-window-map-and-mob-save-off-the-menu.md) · accepted · ui, input, menus
- [0166 — In the Blue Mountains halls the great cavern and its pool are rough natural rock; every other walled room is dwarven](0166-gabil-felak-rough-natural-rock-rest-of-the-halls-dwarven.md) · accepted · walls, kits, culture, blue-mountains, caves
- [0184 — Game messages: one place table decides where each is shown; the community timer tables may be copied as they are](0184-game-messages-one-place-table-and-community-effect-timings.md) · accepted · hud, ui, protocol
- [0191 — Effects split: troubles in a right-edge column that grows upward, good effects in the row under the portrait](0191-effects-split-troubles-in-a-right-edge-column-that-grows-upward-good-e.md) · accepted · hud, ui
- [0194 — Windows have a small and a large size: small fits beside the room info, large may cover it](0194-windows-have-a-small-and-a-large-size-small-fits-beside-the-room-info.md) · superseded by 0235 · ui, hud
- [0195 — Windows use a larger type scale than the in-play HUD](0195-windows-use-a-larger-type-scale-than-the-in-play-hud.md) · accepted; numbers superseded by 0224 · ui, hud
- [0235 — Windows take the area up to the player's frame; the inventory fills most of it](0235-windows-take-the-area-up-to-the-player-frame.md) · accepted · ui, hud
- [0236 — A key runs on press unless a bound combo names it; every key is a rebindable binding](0236-a-key-runs-on-press-unless-a-bound-combo-names-it-every-key-is-a-rebin.md) · accepted · ui, input
- [0238 — A key cycles a list its setting owns; a held key peeks through one owner](0238-a-key-cycles-a-list-its-setting-owns-a-held-key-peeks-through-one-owne.md) · accepted · ui, input
- [0264 — Spell effects are muted and short, grow with the spell's level, and one fx player draws them](0264-spell-effects-are-muted-and-short-grow-with-the-spell-s-level-and-one.md) · accepted · combat, rendering, effects
- [0268 — A spell's impact is drawn on the one struck at its answer; harm and dispel evil centre there](0268-a-spell-s-impact-is-drawn-on-the-one-struck-at-its-answer-harm-and-dis.md) · accepted · combat, rendering, effects
- [0274 — The zone music ships under CC BY-SA 4.0 in the base release, while alpha testing only](0274-the-zone-music-ships-under-cc-by-sa-4-0-in-the-base-release-while-alph.md) · accepted · assets, audio, release
- [0276 — The sound strip is mute plus one panel with a tick and a slider per channel](0276-the-sound-strip-is-mute-plus-one-panel-with-a-tick-and-a-slider-per-ch.md) · accepted · ui, hud, audio
- [0277 — One store and one pass for the player's line rules now; the matcher stays in the client until FEAT.456](0277-one-store-and-one-pass-for-the-player-s-line-rules-now-the-matcher-sta.md) · accepted · log, ui, input, architecture

## By tag

- **acceptance**: 0029, 0063, 0064
- **agents**: 0160, 0206, 0253
- **animation**: 0208
- **architecture**: 0001, 0002, 0009, 0010, 0017, 0019, 0034, 0041, 0042, 0060, 0121, 0169, 0170, 0172, 0173, 0175, 0176, 0177, 0179, 0183, 0207, 0212, 0213, 0239, 0255, 0256, 0257, 0260, 0262, 0265, 0272, 0277
- **art**: 0003, 0012, 0065, 0067, 0074, 0075, 0076, 0077, 0106, 0107, 0114
- **assets**: 0024, 0152, 0153, 0181, 0208, 0254, 0274
- **audio**: 0213, 0272, 0274, 0276
- **bake**: 0017, 0028, 0033, 0035, 0041, 0042, 0046, 0048, 0049, 0050, 0051, 0070, 0071, 0073, 0080, 0100, 0132, 0136, 0137, 0140, 0149, 0150, 0151, 0168, 0180, 0185, 0212, 0216, 0228, 0231, 0234, 0239, 0241, 0256, 0257, 0260, 0261, 0262, 0265, 0273, 0286
- **blue-mountains**: 0087, 0089, 0104, 0157, 0166, 0218
- **bridges**: 0228, 0249
- **bugs**: 0019
- **camera**: 0068, 0069, 0092, 0113, 0114
- **canyons**: 0054, 0168
- **caves**: 0040, 0043, 0083, 0084, 0089, 0091, 0095, 0106, 0132, 0136, 0142, 0150, 0157, 0166, 0185, 0218, 0229, 0247, 0249
- **ceilings**: 0186, 0190
- **channel**: 0201
- **cities**: 0036, 0105, 0109, 0127, 0128, 0135, 0154, 0167, 0171, 0174
- **client**: 0223, 0272
- **combat**: 0264, 0268
- **communication**: 0030
- **culture**: 0007, 0056, 0074, 0086, 0104, 0126, 0147, 0150, 0166, 0174, 0231
- **data**: 0047, 0055, 0060, 0120, 0175
- **deathtraps**: 0013, 0081, 0142
- **dial**: 0068, 0069
- **directions**: 0014, 0098
- **discovery**: 0011, 0039, 0145, 0162, 0164
- **distance**: 0215
- **distribution**: 0199
- **docs**: 0057, 0094, 0096, 0141
- **doors**: 0038, 0039, 0042, 0079, 0082, 0083, 0129, 0131, 0145, 0162, 0164
- **dwarven**: 0186, 0190
- **dwarves**: 0074, 0150
- **edges**: 0257
- **effects**: 0264, 0268
- **elven**: 0174
- **entrances**: 0038, 0040, 0043, 0046, 0050, 0059, 0082, 0099, 0100, 0101, 0131, 0132, 0147, 0154, 0155, 0158, 0249
- **exits**: 0014, 0044, 0045, 0052, 0053, 0097, 0098
- **facts**: 0231
- **figures**: 0090, 0112, 0113
- **floors**: 0074, 0186, 0190
- **folk**: 0215
- **ground**: 0066, 0067
- **growth**: 0211
- **hand**: 0210, 0232
- **heights**: 0005, 0017, 0018, 0053, 0103, 0119, 0168, 0180, 0203, 0260
- **hills**: 0053, 0061
- **houses**: 0062, 0079, 0085, 0086, 0126, 0128, 0134, 0135, 0146, 0163, 0215, 0216, 0231, 0232, 0259
- **hud**: 0016, 0115, 0116, 0117, 0123, 0125, 0184, 0191, 0194, 0195, 0224, 0225, 0226, 0227, 0235, 0276
- **icons**: 0158, 0167, 0171
- **input**: 0148, 0156, 0159, 0162, 0164, 0165, 0213, 0214, 0236, 0238, 0251, 0272, 0277
- **instances**: 0023, 0044, 0046, 0059, 0085, 0087, 0093, 0099, 0100, 0101, 0109, 0110, 0131, 0138, 0147, 0154, 0155, 0158, 0167, 0171
- **keys**: 0255
- **kits**: 0007, 0056, 0095, 0104, 0150, 0166, 0174, 0208, 0218, 0229
- **land**: 0003, 0005, 0017, 0018, 0033, 0035, 0043, 0052, 0053, 0054, 0061, 0062, 0081, 0100, 0101, 0102, 0119, 0142, 0144, 0151, 0155, 0167, 0168, 0171, 0180, 0187, 0247, 0261, 0286
- **land-cover**: 0065, 0066, 0067, 0068, 0072, 0076, 0211
- **landing**: 0027, 0028, 0051, 0057, 0073, 0080, 0137, 0139, 0140, 0149, 0152, 0200, 0241, 0273, 0285
- **launcher**: 0209, 0221, 0278
- **layout**: 0002, 0004, 0008, 0009, 0014, 0018, 0020, 0023, 0045, 0084, 0089, 0095, 0097, 0098, 0108, 0109, 0110, 0118, 0138, 0157, 0180, 0187, 0202, 0203, 0228
- **log**: 0001, 0125, 0156, 0213, 0214, 0277
- **lore**: 0124
- **map**: 0265
- **map-edits**: 0006, 0010, 0045, 0064, 0138, 0187
- **memory**: 0244
- **menus**: 0165
- **meshy**: 0026, 0058, 0077, 0078, 0088, 0111, 0153
- **miniatures**: 0023, 0044, 0097, 0110, 0127, 0147, 0180, 0187, 0234
- **mmapper**: 0009, 0034, 0120, 0121, 0122, 0123, 0169, 0170, 0172, 0176, 0188, 0255, 0265
- **models**: 0024, 0026, 0058, 0062, 0077, 0078, 0079, 0082, 0085, 0088, 0090, 0092, 0093, 0105, 0111, 0112, 0128, 0129, 0133, 0134, 0146, 0151, 0152, 0153, 0155, 0161, 0197, 0208, 0215, 0216, 0231, 0232, 0254, 0259
- **mountains**: 0004, 0054, 0102
- **naming**: 0192
- **native**: 0178, 0182, 0188, 0189, 0278
- **network**: 0223
- **openings**: 0038
- **overlays**: 0010, 0020, 0130, 0232, 0255
- **pandora**: 0004, 0005, 0008, 0020, 0118, 0119
- **perf**: 0242, 0243, 0244, 0251, 0258, 0262, 0269, 0270
- **performance**: 0031, 0078
- **pictures**: 0070
- **placement**: 0072, 0133, 0151, 0163, 0210
- **privacy**: 0250
- **process**: 0006, 0015, 0019, 0021, 0022, 0025, 0027, 0029, 0030, 0032, 0037, 0048, 0049, 0051, 0057, 0063, 0064, 0070, 0071, 0073, 0080, 0094, 0096, 0137, 0139, 0140, 0141, 0143, 0149, 0152, 0154, 0160, 0161, 0200, 0201, 0204, 0206, 0212, 0239, 0241, 0253, 0273, 0285
- **project**: 0192
- **props**: 0055, 0072, 0091, 0107, 0133, 0210
- **protocol**: 0001, 0034, 0121, 0122, 0123, 0162, 0169, 0170, 0172, 0175, 0176, 0184, 0223
- **ratchets**: 0032
- **readings**: 0008, 0047, 0052, 0055, 0060, 0061, 0065, 0103, 0107, 0118, 0119, 0120, 0130, 0131, 0202, 0211
- **references**: 0075, 0124
- **release**: 0177, 0178, 0179, 0181, 0182, 0183, 0189, 0193, 0196, 0197, 0198, 0199, 0207, 0209, 0217, 0220, 0221, 0254, 0256, 0262, 0269, 0274, 0278, 0282, 0283, 0284
- **render**: 0242, 0243, 0269
- **rendering**: 0031, 0069, 0092, 0106, 0114, 0116, 0258, 0264, 0268, 0270
- **repositories**: 0096, 0141, 0188
- **roads**: 0076
- **roofs**: 0174, 0259
- **rooms**: 0013, 0015, 0081, 0108, 0142, 0144, 0186, 0190
- **scale**: 0069, 0089, 0091, 0157
- **secrets**: 0039, 0145
- **security**: 0207
- **sides**: 0003, 0035, 0036, 0041, 0050, 0052, 0061, 0102, 0105, 0127, 0130, 0135, 0234
- **skills**: 0160, 0161, 0253
- **solver**: 0260
- **spaces**: 0002, 0110, 0138, 0144, 0147, 0286
- **special-places**: 0036, 0082, 0083, 0088, 0093, 0103, 0105, 0129, 0155, 0171
- **spending**: 0026, 0058, 0111, 0112
- **start-up**: 0209, 0242, 0243, 0269
- **store**: 0024, 0028, 0153, 0181, 0193, 0196, 0197, 0198, 0254, 0256, 0257, 0260, 0261, 0262, 0265
- **streaming**: 0244
- **studies**: 0204
- **surface**: 0261
- **tests**: 0015, 0020, 0021, 0025, 0032, 0037, 0048, 0049, 0063, 0070, 0080, 0118, 0132, 0137, 0149, 0173, 0212, 0218, 0223, 0285
- **tickets**: 0222
- **tooling**: 0022, 0143, 0173, 0177, 0178, 0182, 0189, 0193, 0196, 0197, 0198, 0217, 0278, 0282, 0284
- **tools**: 0220
- **tripo**: 0112
- **ui**: 0011, 0016, 0113, 0115, 0116, 0117, 0148, 0156, 0159, 0162, 0165, 0184, 0191, 0194, 0195, 0209, 0213, 0214, 0224, 0225, 0226, 0227, 0235, 0236, 0238, 0250, 0276, 0277
- **verifier**: 0025
- **verify**: 0216, 0220, 0222
- **walls**: 0007, 0056, 0086, 0104, 0127, 0134, 0135, 0136, 0147, 0155, 0166, 0218, 0229, 0234
- **water**: 0033, 0050, 0099, 0108, 0171, 0249
- **ways**: 0185, 0228, 0247
