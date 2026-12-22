---
id: "FEAT.41"
kind: "feature"
status: "done"
priority: "P1"
area: "gameplay/comm"
legacy_id: "FEAT.41"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.41 — Tells: remember the last teller, a short key to answer
## Goal and scope

The user, 2026-10-15, reviewing their Powwow warrior setup (`/home/db/mume/powwow`, `m` and `pow/`) for mume3d. Their starter aliases are in the Core profile files in the user folder (aliases.txt, vars.txt, bindings.txt, gags.txt).

Powwow's `te` told the last person who sent a tell. Keep `te` (in the Core profile), and give answering a short key,
maybe a combo like T then E. Remember the last teller automatically from the Log's comm.tell lines (MMapper tags) into
$tell. Check whether MUME has its own `reply` command (Alt+R prompts `reply $0` today).

## Acceptance

- $tell is set from the last incoming tell.
- One short key answers the last teller; Alt+R works against live MUME or is changed.

## Validation

`./run.sh --headless --script tests/last_teller_smoke.gd` (new): $tell from a tell's markup and from Comm.Channel.Text,
not from a keeper's quote, the player's own tell or another channel; Alt+R opens "tell <name>:" and Enter sends
`tell <name> <text>`; `#alias te=tell $tell $0` does the same.

## Decisions and evidence

- 2026-10-15 (claude/tells-groups-logs): $tell is set by `LastTeller` (src/runtime/session/last_teller.gd) from two of MUME's
  own structured sources, not from the text: MUME's XML markup of the tell (MMapper.Xml.Element tag `tell`, whose
  `character` child names the speaker; seen live 2026-10-11) and GMCP Comm.Channel.Text on the `tells` channel
  (Comm.Channel.List names it; its `talker`). MMapper's Log.Line `comm.tell` carries no name, so it is not used; no
  MMapper change was needed. A keeper's quote ("The innkeeper tells you ...", marked up as a tell) and the player's own
  tell are left out.
- MUME's `reply` is the boards' command (storage/logs-survey: 2006 board news "If you reply to a message on a board,
  you can now automatically quote ... > reply quoted 1234"); nothing shows it answering tells. So Alt+R's default is
  now `#prompt tell $tell: tell $tell $0`, a Prompted binding labelled "tell <name>:" (a #prompt label's variables
  are filled as it opens, CommandRunner.ask()). `te` stays the user's own Core profile alias (`tell $tell $0`), as
  in Powwow (`m`:153-157); no alias is shipped.
- A two-key combo (T then E) is left to FEAT.45 (the input session's combos); Alt+R is the short default key.
- Unverified: whether live MUME sends Comm.Channel.Text for tells (the 2026-10-11 capture had only a keeper's
  tell, which came as markup alone); either source suffices.

## Handoff / resume

Updated: 2026-10-15 (Europe, local)
Commit: mume3d claude/tells-groups-logs fbee1b876 + e1d4cf44a
Implemented: $tell from tells (markup + Comm.Channel.Text); Alt+R = Prompted 'tell <name>:'.
Validation: quick_gate PASSED 8/8 at e1d4cf44a (live_capture, last_teller, group_asks, input_layer, command_engine smokes + architecture/scripts/overlay; /tmp/mume3d-gate-131766)
Next action: coordinator lands claude/tells-groups-logs (and MMapper claude/hand-raised for 42/44)
Blockers / unverified: Whether live MUME sends Comm.Channel.Text for tells; look of the field in the game.
Proposed TODO / changelog text: FEAT.41 Tells: whoever told you last becomes $tell automatically, and Alt+R opens 'tell <name>:' to answer them (the user's `te` alias works too). Reason: Powwow's te; MUME's own `reply` turned out to be the boards' command, so Alt+R no longer sends it. Remaining check: a real tell in live play.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
