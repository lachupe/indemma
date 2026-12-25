---
id: "FEAT.42"
kind: "feature"
status: "done"
priority: "P2"
area: "gameplay/group"
legacy_id: "FEAT.42"
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.42 — Group tell button, and a group button beside a player who raises a hand

## Triage 2026-10-29

Reopened 2026-10-29, re-scoped. The user, 2026-10-29, on the MMapper work this record reports as built: "no commits anywhere lying around". It exists in no MMapper ref (audit TR-6/C2-7: the commit is not a valid object, the branch is gone, `git log --all -S` finds nothing). Built and on main (the client): the group tell (G and the gtell button, `tell group`), and GroupAsks' 'group' button for a raised hand (src/runtime/hud/group_asks.gd, tests/group_asks_smoke.gd, synthetic). Left: MMapper's reading of a raised hand, `MMapper.Room.HandRaised` (TestFrontend `roomHandRaisedTest`; branch claude/hand-raised, then thought gone), without which the button never shows; then the look in live play.

## Triage 2026-11-12 (ThinkPad UI-7 worker)

The 2026-10-29 triage was wrong about MMapper: the commit "MMapper.Room.HandRaised: a player raising a hand to be
grouped" (the claude/hand-raised one) is in MMapper `mume3d` (`git log origin/mume3d -S parseHandRaised`), with
`parseHandRaised()` (src/parser/CharFollowers.cpp), its call in mumexmlparser.cpp, TestFrontend `roomHandRaisedTest`
and the golden frame `tests/golden/frontend/MMapper.Room.HandRaised.json`. The chain is whole on both mains: MMapper
reads the line, sends MMapper.Room.HandRaised; Indemma's Protocol constant, GroupAsks (mounted in explorer_root.gd,
routed on the package) and group_asks_smoke. Nothing to build but one hardening:

- The line in real MUME logs (keep/mume-logs, 100+ hits): "Tipp raises his hand." (the usual shape, 44 of the lines), "Ellara raises her
  hand.", enemies "*an Orc* raises his hand." (dropped), the player's own "You raise your hand." (dropped), and a
  prompt run into the line without a GO-AHEAD: "!O cSW HP:Fine>Tipp raises his hand.", which gave the keyword "O".
  The whole-line match is the anchor: an emote always begins with the emoter's own name, so the keyword (the
  name's first run of letters) cannot name somebody else.
- Decided by Fable, 2026-11-12, user asleep: a name holding `>` is no raised hand (MMapper sends nothing). Taking
  the text after the `>` would let an emote ("Bar >Tipp raises his hand.") put a button on a player who did not
  ask; a missed hand costs one typed `group`, and in MMapper prompts normally come as their own chunk. Later, only if
  misses show up: accept the glued line when the text before it is exactly the last prompt MMapper saw.
- Decided by Fable, 2026-11-12, user asleep: the client stays as built (button only on click, 90 s, hidden while the
  figure is off screen, no tooltips); no leader-only rule (MUME refuses a `group` that cannot be done, and a
  leader rule would hide the button when starting a new group).
- Built: MMapper feat/hand-raised (rule tests for the glued prompt and the emote), the spec line in
  docs/specs/mmapper_frontend_protocol_spec.md.

Open questions (morning live check, the user's char): does a raised hand show the "group" button beside the right
figure, and does it find a figure whose Room.Chars name differs from the line's first word? A named NPC without an
article ("Gollum raises his hand.") would get a button whose `group` MUME refuses; harmless, noted.

## Goal and scope

The user, 2026-10-15, reviewing their Powwow warrior setup (`/home/db/mume/powwow`, `m` and `pow/`) for Indemma. Their starter aliases are in the Core profile files in the user folder (aliases.txt, vars.txt, bindings.txt, gags.txt).

"We need a button for group tell in Indemma. We also need group support implemented for that." And instead of
auto-grouping: "Add a button 'group' when someone raises his hand in a room? Right next to him." Related: 10.13
Groups, 12.x group frames and sync.

## Acceptance

- A group tell button (opens the prompted field for gtell).
- When someone in the room raises a hand, a small "group" button shows beside that figure and groups them.

## Validation

`./run.sh --headless --script tests/group_asks_smoke.gd` (new; synthetic, no map). MMapper: TestFrontend
`roomHandRaisedTest` (parse cases and the package).

## Decisions and evidence

- Closed 2026-10-25 by test: group_asks_smoke (a raised hand gets a group button that sends `group NAME` only on click; the group-tell button opens the Prompted field for `tell group` and shows only with a group), fast tier passed on 9bbb62649.

- 2026-10-15 (claude/tells-groups-logs): group support that existed and was reused: GroupState (GMCP Group.*),
  GroupFrames (the column under the player's frame, 12.x), FollowersState. Missing for this record: a group-tell
  control and any reading of a raised hand. Added the minimum, as one feature node `GroupAsks`
  (src/runtime/hud/group_asks.gd), wired through `Contexts.commands.run()` (a Command a button runs, CommandRunner.run()):
  - a small plain "gtell" button just under the group's column, shown while the player has a group (a member
    besides the player and creatures); it opens the Prompted field "gtell:" and Enter sends `tell group <text>`.
    MUME's group tell is `tell group ...` (logs-survey: "tell group ok jag e låg" answered "You tell the group
    '...'"); `gtell` itself was not seen in the logs, so it is not used;
  - a small "group" button beside a player in the room who raised a hand, from a new MMapper event
    `MMapper.Room.HandRaised {name, keyword, text}` (MMapper branch claude/hand-raised; spec section added).
    Real lines: "Tipp raises his hand.", "Zmej raises his hand.", "-Misfit the Mountain Troll- raises his hand."
    (storage/logs-survey), the user's powwow `^$1 raises $2 hand`. Only the click sends `group <keyword>`; the button
    goes when they join the group, after 90 s, or on the click, and hides while their figure is not on screen.
    NPCs (an article) and enemies (`*an Orc*`) get none (MMapper filters them).
- The user, 2026-10-15: group tell "is one of the most used command, needs a hotkey, like g". G (play context, a
  default Prompted binding in InputBindings.DEFAULTS, rebindable) opens the same "gtell:" field as the button.
- No tooltips; HUD muted small buttons (HudStyle.bare_button / soft_button).
- Unverified: the look and placement in the running game (headless only; no picture taken), and the button on a
  figure whose Room.Chars name differs from the line's first word.

## Checked 2026-12-19 (FEAT.482 worker, laptop)

Everything FEAT.42 asks for is on both mains; nothing is missing to build:
- Indemma origin/main: src/runtime/hud/group_asks.gd (gtell button `#prompt gtell: tell group $0`, the raised-hand
  "group" button), mounted by `explorer.add_feature(GroupAsks.new())` in src/runtime/app/explorer_root.gd:63, the
  package constant `Protocol.MMAPPER_ROOM_HAND_RAISED` (protocol.gd:133), G bound in data/config/system/keys.txt:196
  (`#bind G=#prompt gtell: tell group $0`), tests/group_asks_smoke.gd. That smoke passed in today's gates (test machine
  and laptop) on claude/feat-482-42-group-59cef5 (FEAT.482, which reuses the same button for a new follower).
MMapper: https://github.com/lachupe/MMapper.git mume3d 9416e02b
- "MMapper.Room.HandRaised: a player raising a hand to be grouped", `parseHandRaised`
  called in src/parser/mumexmlparser.cpp:474, TestFrontend cases (tests/TestFrontend.cpp). The golden frame named
  in the 11-12 triage is no longer a file: ARCH.4 (203d1137) made golden frames one per builder.
Next: the live look (the user's character, told first): `raise` by another player puts "group" beside the right
figure; G and the gtell button open the group tell field. Or a picture of both, then the record is done.

## Handoff / resume

Updated: 2026-11-12. MMapper feat/hand-raised (on `mume3d`), Indemma feat/ui-package-7 (ticket, spec). Next action: the
integrator lands MMapper feat/hand-raised into `mume3d`, then Indemma feat/ui-package-7; then the morning live check
above, after which the record is done.
MMapper: https://github.com/lachupe/MMapper.git feat/hand-raised 8934d944

Earlier handoff (2026-10-15):

Updated: 2026-10-15 (Europe, local)
Commit: Indemma claude/tells-groups-logs e30c88048 (the hand reading on claude/hand-raised, since in `mume3d`)
Implemented: G and a gtell button under the group open the group tell; 'group' button beside a raised hand (MMapper.Room.HandRaised).
Validation: quick_gate PASSED 8/8 at e1d4cf44a (live_capture, last_teller, group_asks, input_layer, command_engine smokes + architecture/scripts/overlay; /tmp/indemma-gate-131766)
Next action: coordinator lands claude/tells-groups-logs (and MMapper claude/hand-raised for 42/44)
Blockers / unverified: Look and placement in the running game; matching a figure whose Room.Chars name differs from the line's first word.
Proposed TODO / changelog text: FEAT.42 Group asks: G (or a small gtell button under the group frames) opens the field for a group tell (MUME's `tell group`), and when a player in the room raises a hand a small 'group' button appears beside them; one click groups them, nothing is automatic. Reason: the user's Powwow review, instead of auto-grouping. MMapper now reads the raised hand (MMapper.Room.HandRaised). Remaining check: see both buttons in live play.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Refresh 2026-12-22

On main on both sides: `ROOM_HAND_RAISED` is read in src/runtime/session/protocol.gd and drawn by src/runtime/hud/group_asks.gd. "Coordinator lands ..." is over. Open: an independent review and the named check (tests/group_asks_smoke.gd). The live look belongs to FEAT.482 (group commands).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
