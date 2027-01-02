---
id: "PERF.327"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Cut main-thread session.decode and scrollback-cap line insertion CPU time by at least 2x with identical package validation and RichTextLabel output"}
worker_size: "medium"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "protocol_decoder_smoke, line_fates_smoke, mumecore_godot_smoke, and indemma-libs ctest"
deep_check: "Main-thread session.decode and console transcript burst timing over a 2,000-line packet feed at scrollback cap"
track: "Performance track"
---

# PERF.327 — Remove redundant JSON parses, UTF round-trips, and per-line copies across mumeproto, ProtocolDecoder, LineEngineNode, and ConsolePanel
## Goal and scope

Request: the user, 2027-01-02: "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell".
Outcome: eliminate multi-parse JSON round-trips, redundant UTF-8/UTF-16/UTF-32 conversions, eager error-path string formatting, per-line action-table deep copies, and $O(N)$ scrollback-cap rebuilds across `mumeproto`, `MumeCore` (`InProcessPeer`), `LineEngineNode`, `ProtocolDecoder`, `CommandEngine`, `ActionFacts`, and `ConsolePanel`.
Depends on: none (`PERF.326` touches `mumetext`/`mumecore` line readers; coordinate `indemma-libs` branch order if run in parallel).
Constraints: runtime-only (zero rebake; verify `python3 -m bake.needs` wakes nothing). Preserve all security and shape bounds of ADR 0223 (`ProtocolDecoder`, `LinkLimits`) and exact `LineFates` / `ConsolePanel` behaviour.

Fact and owner: `link.package_valid` (`src/runtime/session/protocol_decoder.gd:decode`); `link.edge_limits` (`src/runtime/session/link_limits.gd:LinkLimits`).

## Acceptance

- `GmcpMessage(GmcpMessageTypeEnum, GmcpJson)` stores `m_type` directly without running `toGmcpMessageType`'s 110-branch string scan and parses `m_document` lazily; `FrontendReplayCache` reuses parsed JSON documents instead of re-parsing 2–5 times per `Room.Chars.Update`; `FrontendSubscriptions::wants` indexes an $O(1)$ bitset/table; and `InProcessPeer` receives `(name, json)` directly without `std::ostringstream` concatenation -> UTF-16 `QString` -> UTF-8 split.
- `ProtocolDecoder.decode()` skips `body.to_utf8_buffer().size()` whenever `body.length() * 4 <= LinkLimits.MAX_MESSAGE_BYTES`, formats `problem()` field paths lazily only when a validation error actually occurs, and validates WebSocket UTF-8 without 5 full-frame buffer allocations + PCRE2 `RegEx.sub` on non-ASCII text.
- `LineEngineNode` caches `static const StringName` keys, performs single-lookup field reads, converts strings directly between Godot UTF-32 and Qt UTF-16 (`QString::fromUcs4` / `String::utf16`) without intermediate UTF-8 heap buffers, and `WildcardPattern::match` uses stack/small buffers instead of 3–9 heap `std::vector` allocations per match attempt (`LineFates.width_of` also drops its throwaway `to_utf8_buffer()`).
- `CommandEngine.hear()` checks for fired actions before duplicating `_by_key`; `CommandEngine.fate_of_entry()` stops eagerly evaluating `AnsiText.strip()` when `"plain"` is already present; `ActionFacts.gather()` avoids `known.rows.duplicate(true)` when skills have not changed; and `ConsolePanel` trims at `scrollback_lines` without per-line full-array `.slice()` copies or 10,000-line `render_all()` BBCode re-parses in `drop_oldest` on multi-paragraph entries (`remove_paragraph(0)` loop instead).

## Validation

- `tests/protocol_decoder_smoke.gd`
- `tests/line_fates_smoke.gd`
- `tests/mumecore_godot_smoke.gd`
- `indemma-libs` `ctest` suite
- Timed 2,000-package / scrollback-cap burst benchmark before and after on the test machine.

## Decisions and evidence

- Static runtime CPU review of 2027-01-02 (`docs/plan/runtime-cpu-track.md`):
  - `mumeproto/src/mumeproto/GmcpMessage.cpp:47-73`, `FrontendReplayCache.cpp:19-24, 80-166`, `FrontendSubscriptions.cpp:69-83`, `mumecore/src/frontend/FrontendServer.cpp:587-593`, `mumecore/src/core/MumeCore.cpp:71-88`.
  - `src/runtime/session/protocol_decoder.gd:243-289, 337, 354-366`: `body.to_utf8_buffer().size()` on every package, `valid_utf8()` 5-buffer + regex pass, and eager `"%s.%s" % [at, field]` / `at + "[]"` string allocations on every valid field/element.
  - `native/mumecore_godot/src/line_engine_node.cpp:19-39, 78-184`, `mumeproto/src/mumeproto/WildcardPattern.cpp:54-106`, `src/runtime/session/line_fates.gd:43-66, 123-129`.
  - `src/runtime/hud/command_engine.gd:1731, 1889`, `src/runtime/session/action_facts.gd:345`, `src/runtime/features/console_panel.gd:862-881, 1251-1265, 1577-1591`, `src/runtime/session/important_log.gd:134`, `src/runtime/session/text_feed.gd:20`.

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none
Implemented: nothing yet
Validation: not run
Next action: Fable decides whether to split the `indemma-libs`/`mumecore_godot` half from the GDScript `ProtocolDecoder`/`CommandEngine`/`ConsolePanel` half into two sequential commits/branches.
Blockers / unverified: none
