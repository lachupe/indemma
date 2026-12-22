---
id: "FEAT.36"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
legacy_id: "FEAT.36"
owner: "unassigned"
closed: "2026-10-16"
---

# FEAT.36 — A Log filter to hide the client's own automatic commands (the (auto) lines), all or per source
## Goal and scope

The user, 2026-10-15, on FIX.213's "(auto: ...)" Log lines: "Maybe this log belongs to a special 'filter me out'
option later." A way to hide, in the Log tab, every line the client writes for a command it sent by itself
("· inventory (auto: inventory window)", "· examining the hardened ranger (auto: collector)"), all at once or one
source at a time. Hiding only: the commands still go, Main (the full transcript) is unchanged, and the collector's
reply-swallowing (FIX.213) is not affected.

Owned paths: `src/runtime/features/console_panel.gd` (the Log tab's lines and `log_entries`), `src/runtime/session/auto_commands.gd`
(the sources), the menu entry or Log menu that gets the toggle, the settings file it is kept in.

## Acceptance

- One switch hides all (auto) lines in the Log tab; a per-source choice hides one source's (collector, inventory
  window, shop window, guild window, trophies window, innkeeper card, character select, character sheet, skills,
  level check).
- Switching back shows the lines written meanwhile (they are kept, only not shown) or, if that is too costly, the
  record says they are dropped while hidden.
- The choice is kept between runs.

## Validation

Extend `tests/quiet_looks_smoke.gd`: hidden lines absent from the Log tab, present again when shown, other Log lines
unchanged. Gate `tools/quick_gate.sh quiet_looks_smoke log_hookup_smoke`.

## Decisions and evidence

- What a filter keys on (in place since FIX.213, branch fix/auto-lines): every (auto) line has its own entry in
  `ConsolePanel.log_entries`, `AutoCommands.entry()`: `{local: true, route: "log", source: "<label>", tags: ["auto",
  "auto:<label with dashes>"]}` (e.g. `auto:inventory-window`). MMapper's ranked lines carry MMapper's `tags` and a
  `rule`; none has `local` or the `auto` tag. The cut belongs in the Log tab's rendering, not in AutoCommands (which
  should keep counting and coalescing either way).
- There is no Log filter UI today. The Log's only per-line control is the right click on a ranked line, which opens
  MMapper's rule editor (LogRuleEditor); an (auto) line's right click opens nothing. The transcript's one filter is a
  View menu check, "Room descriptions in the transcript" (`src/runtime/app/main_menu.gd`, `view.transcript_descriptions`).
- Related, landed on main meanwhile: FEAT.34 (a client-side Gag engine over MMapper's Log, with groups switched
  on/off, ADR 0001) and FEAT.35 (a Gag editor from a Log line). The (auto) lines could be one built-in Gag group
  per source ("auto: inventory window", ...) in that engine, switched like any group, rather than a filter of
  their own; matching on the entry's `auto:<source>` tag, not on the text. If FEAT.34 lands first, this record
  is best done as that group.
- The toggle's place (2026-10-16, the coordinator's brief for the user's pick of FEAT.36: "the menu or the Log's own
  menu"): (a) and the Log's menu, i.e. a View check for all, and the per-source checks in the Log's right-click menu
  beside the Gag and Highlight groups. Not as Gag rules: a Gag drops a line for good, this filter must bring it back.
- Former question for the user: where should the toggle live?
  (a) a View menu check beside "Room descriptions in the transcript", e.g. "Automatic commands in the Log", with a
  submenu of sources for the per-source choice;
  (b) the right click on an (auto) line: "Hide lines from the <source>" / "Hide all automatic lines";
  (c) both;
  (d) as Gag groups in FEAT.34's engine, wherever its groups are switched.

## Handoff / resume

Updated: 2026-10-16 Europe/Berlin
Commit: branch claude/feat-36-log-filter (see the coordinator handoff for the sha)
Implemented:
- `ConsolePanel` (src/runtime/features/console_panel.gd): every Log-tab line is kept in `_log_all` (line + entry, scrollback
  long), shown or not; `log_hides(entry)` leaves out an entry tagged `auto` while all are hidden or its `source` is;
  `set_auto_shown(source, shown)` ("" = all) rebuilds the tab (`refilter_log()`), so lines written while hidden come
  back in their places. Every Log line now has an entry (plain `write_to("log")` lines get `{}`), so `log_entries`
  always matches the tab's lines. `auto_filter_settings()` / `restore_auto_filter()`; signal `auto_filter_changed`.
- `AutoCommands.SOURCES`: every source in menu order (log off dialog included).
- `LogMenu`: "Automatic commands" section, "All automatic commands" and one check per source (greyed while all are
  out). `MainMenu`: View > "Automatic commands in the Log". Kept in user://map-loader.json as `log_auto`
  `{all: bool, hidden: [source]}`; a missing key shows all.
- Not touched: AutoCommands' counting, coalescing and swallowing; Main; the commands sent.
Validation: `tools/quick_gate.sh quiet_looks_smoke log_hookup_smoke` PASSED (5 of 5, 2026-10-16). quiet_looks_smoke's
`log_filter()`: all hidden (world lines unchanged, in order), written meanwhile and back in place, one source,
settings round trip, the Log menu's checks. `log_tab()` in that test now strips BBCode: the user's own highlights.txt
bolds "excellent" in the condition line, which had failed the older "player's own examine" check on this machine.
Next action: the user's check (docs/revision.md, FEAT.36 row).
Blockers / unverified: not seen live; the menu's look not seen on screen.
Proposed TODO / changelog text: FEAT.36 the (auto) lines of the client's own commands can be hidden in the Log, all
(View > Automatic commands in the Log) or one source at a time (the Log's right-click menu); kept between runs.

### 2026-10-16 the user

The user: "feat 36, close now. will test later". Closed on the user's word; the live check is the user's.
