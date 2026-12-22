---
id: "FEAT.457"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-09"
---

# FEAT.457 — Client language in tt++ form with Mudlet's rule shape: aliases, keys, variables, actions
## Goal and scope

The user (2026-12-02): "Shall we move to more mudlet and cockpit alike style in general then? Aliases, hotkeys? For me
its ok, anyways i will convert with your help". Earlier the same day: "There is no need to repeat powwow patterns, take a
look at mumecockpit or mudlet too."

The client language moves from powwow's syntax to tt++'s (MUME Cockpit, webcockpit) with Mudlet's rule records and group
tree: aliases, keys (`#macro`), variables, actions, gags, highlights, substitutes, classes. One conversion tool for the
shipped files, presets and players' files (with `.bak`); the powwow parser deleted. ADR 0214.

Fact and owner: "the player's line rules" and "the player's bindings": the client language's layer files (ADR 0159);
the parser is the one owner; rows added in docs/contracts/facts.json by the building branch.

## Acceptance

- Every shipped and preset file, and the user's own include, reads in tt++ form; nothing parses powwow syntax.
- The keys window and the rules editor write the same lines the console does.
- A player's old files convert once, with a `.bak`, and say so in the Info tab.

## Validation

Parser and conversion unit tests over every shipped file; config_include_smoke; quick_gate.

## Decisions and evidence

- ADR 0214 (the user's direction, 2026-12-02); the study <storage>/line-engine-1202/modern-clients.md.
- Lands before ADR 0213's step 3 (FEAT.456), so the engine parses one language.

## Decisions and evidence (2026-12-03)

- 2026-12-03, the user, on our verbs that clash with tt++ (#prompt is tt++'s split-screen prompt line; #show is read as
  tt++'s #showme): "TinTin++ meanings; ours #ask/#showin". So `#prompt` and `#showme`/`#show` keep tt++'s meanings;
  our `#prompt LABEL: COMMAND` becomes `#ask`, our `#show ZONE TEXT` becomes `#showin`. Slice 3 renames them in the
  client, the shipped files and the user's own, and check_verb refuses the old names.
- 2026-12-02/03, from the binding slice (feat/ttpp-binding-457, landed w5): the reader lacks the old keypad names
  (Keypad Add, Keypad Subtract, Keypad Enter, Keypad Period) and does not read `#nop {off}` as a rule switched off
  (ADR 0214 item 8): both are slice 3's first steps.
- 2026-12-03, the user (a converter into Indemma for other clients' scripts): "I'd ignore it and write a comprehensive
  manual for AI's to convert their configs in ours". The manual, data/help/ai-config-manual.md with every example tested
  by tests/test_ai_config_manual.py, lands with slice 3.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: feat/line-engine (the ADR and this record)
Implemented: nothing yet
Validation: none
Next action: the C++ tt++ parser in indemma-libs (mumeproto), first (the user, 2026-12-02: "first create the language handler"); ADR 0214 items 5-7
Blockers / unverified: none

Slice 1 (2026-12-02, a worker of the Release build session): the tt++ reader in indemma-libs mumeproto, branch
feat/ttpp-reader-457 @ 3c1e18fa374f (lachupe/indemma-libs, pushed, not merged): TtPattern (the pattern compiler: every
tt++ wildcard, ranges, %!, %i, anchors, {regex}; segments with capture slots, the required literal for the prefilter),
TtRegex (the {regex} parts and a reference match), TtKeys (webcockpit's key names, tt++ escapes, the old `Keypad 8`),
TtScript (a lossless document; rule records of #action #alias #gag #highlight #substitute #variable #macro #class and
#un..., #route #sound; diagnostics with line numbers; checkIndemmaVerbName for the client's registry). Tests: 17 in
TestTtScript; all 29 indemma-libs tests pass (checked by the session). Notes: <storage>/feat457/NOTES.md.
Open for the user: how a single rule is written switched off (tt++ has no flag); `Alt+ArrowLeft` (webcockpit's) or
`Alt+Left` as the written arrow name. Next: the GDExtension binding and the powwow -> tt++ converter (with .bak).
Answered 2026-12-02 (the user: "questions 1 and 2 - agree"): a single rule off is `#nop {off} #action {...}`, a powwow
label becomes a `#class` (closed = off); arrows written `Alt+ArrowLeft`. ADR 0214 items 8-9.

### 2026-12-06 (Fable client review)

- Fable's client review (<storage>/ui/client-review-fable.md, 5.2 items 1 and 8, 5.4 step 1): slice 3 is step 1 of the client-language plan, first; no new verb is built before it (`#audio` was the last in the old engine; its brace splitter `CommandEngine.arguments` goes in this slice). The owner of the track is now Spells and skills (the Coordinator's routing). The clashes `#list` and `#button` are settled here by `TtLanguage.check_verb` run over the whole registry (rename ours, keep tt++'s meaning free). Steps 2-8 follow as FEAT.545, FEAT.546, FEAT.547, FEAT.548, FIX.961, FEAT.549 (FEAT.541 is step 3).

### 2026-12-09 (ADR 0302: powwow form stays)

Superseded by ADR 0302 (the user, 2026-12-09: "Yes, I think we should drop transition to tt++, drop the mudlet rule idea. we have editors for players actions."). Slice 3 is not built. What is left is a deletion, done by the first branch of the design's order: the tt++ reader in indemma-libs (TtScript, TtKeys, TtPattern's tt++ surface, TestTtScript), `native/mumecore_godot/src/tt_language.*` and tests/tt_language_smoke.gd. The manual for AIs moves to FEAT.579.
