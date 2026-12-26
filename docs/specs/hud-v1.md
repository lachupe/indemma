# Indemma HUD — implementation specification v1

**10 October 2026 · first implementation baseline, revised with final HUD remarks · design, not shipped functionality**

This is the canonical specification for the first implementation of the HUD discussed with the user. It supersedes conflicting layouts and controls in the earlier research/proposal documents. The earlier study (archive: hud/hud-world-marker-study.html (git tag docs-archive-2026-10-21)) establishes the world-first style and own-health hierarchy. The revisions in this document take precedence over its tabs, footer, separated door selection and room spacing; those changes are not yet reflected in that HTML. Gameplay compatibility extends this specification through the Powwow study (archive: powwow/powwow-gameplay-audit-2026-10-10.md (git tag docs-archive-2026-10-21)); the study's proposals are distinguished from the approved visual decisions here.

Research checkout: `research/hud-room-ux`, `~/mume/indemma-hud-room-ux`. Source inspection at `48426d7d`; the earlier comparison was with fetched main `8b49fcaf`. Reconcile with the implementation branch before coding.

## 1. Scope and priorities

Implement a readable play HUD that keeps the world visible while making the player's health, room contents, communication and actionable state easy to find. Preserve the selected near-black palette and bright, restrained accents.

V1 includes the layout, compact/full transcript behavior, room prose, own/group frames, opponent marker, effect presentation, twelve action slots, and relocation of the existing target/door/quick-action controls. Existing actions must still work through their existing command path. An empty slot can be assigned an existing action; a full Powwow alias interpreter is a subsequent increment.

The gameplay extension must retain the user's command vocabulary and per-character differences. Do not hardcode twelve demo commands as the complete interaction model. The user confirmed using all profiles according to character, with mostly binding and equipment differences, including BN, warrior and shaman play.

Priority during conflict or crowding:

1. Own HP, command input, critical state and current opponent identification.
2. Room contents/exits, direct communication, group health and minimap.
3. Stable action access, other resources and maintained effects.
4. Decorative detail and optional statistics.

These are layout priorities, not permission to discard transcript events or group members.

## 2. Approved screen geography

New raster examples illustrate this revision: small group (archive: captures/hud-v1-2026-10-10/play-small-group.png (git tag docs-archive-2026-10-21)) and twenty-member group (archive: captures/hud-v1-2026-10-10/play-large-group.png (git tag docs-archive-2026-10-21)). These are generated design images; action art, bindings and state are illustrative. Quick-action placement remains provisional. The earlier HTML study has not been updated.

```text
room prose / exits   own portrait + longer bars   group …    grid minimap
ID / copy / details  maintained effects                       game time (on the map)

                         world / opponent marker

                                                     RIGHT-ALIGNED effects
                                                     smaller ongoing states
recent messages flowing upward
                                                     OB  DB  PB
                       target + door + variables     Mood Alertness Cast
                       quick actions (provisional)   alias / equipment buttons
─────────────────      square skill-icon block       system-window buttons
C R W > command input
```

- Top left: compact MUME-like room prose, ordinary exit text and unchanged ID/copy anchor. City/lit/outside use optional inline symbols, not a dedicated line.
- Own frame beside the room, slightly farther left than the preceding study, with longer resource bars. Group continues to its right; minimap stays upper right.
- Lower left: semitransparent recent messages flowing upward above a darker command row, placed near the lower edge. Prompt flags are inline on the input's left. Retain the thin line above input. **No tabs or text below input.**
- Lower right: right-aligned effect changes above smaller ongoing-state text, then a separate compact advanced stats/actions area anchored to the bottom right. Components share alignment without one large enclosing window.
- Lower middle: a self-contained skill block of twelve square icon cells. **Remove the continuous full-width bottom panel**, including its utility text.
- Target, door and other selected variables sit together immediately above the skill/action area. Door selection is no longer detached at the far right.
- Quick actions remain near this cluster as a provisional placement; their exact location is open. They have assignable bindings and may expose many workflows from the alias library.
- Group calls may float in the lower world area. Current opponent state remains attached to its figure in the world.

### Reference dimensions and unresolved geometry

Use layout constraints and UI scaling. The reference play surface was 1440 × 880, excluding the study toolbar. These are starting values, not fixed screen coordinates.

| Element | Initial reference / revision |
|---|---|
| Screen inset | About 24 px; input may approach the bottom safe inset |
| Room prose | About 370–390 px wide, compact line spacing; height follows content/limits |
| Own frame | Keep about 96 px height; widen from 228 px for longer tracks |
| Own portrait | About 66 × 96 px |
| Own HP track | 17 px high, visible numeric value |
| Mana / moves tracks | 9 px high; extend width with HP |
| Own maintained effect icon | About 20 px, within portrait bottom |
| Ordinary group member | About 180 px wide before responsive compaction |
| Minimap | Resize to keep grid/labels readable; preceding 150 px is not mandatory |
| Recent output | About 420 px wide initially; user-resizable width and upward reach |
| Input | About 450 px wide; 32 px row, darker than output backdrop |
| Skill block | Twelve square icon cells; row/grid arrangement follows usable space |
| Stats/actions | Right-aligned rows with stable widths for values and compact button strips |

A candidate own-frame width is 250–270 px with a 15–25 px shift left; these are sizing proposals for the next visual pass. Fit group and room text without overlap before settling them. A single row of twelve skills or a 2 × 6 block may be compared; the user approved a separate squared skill panel, not a specific grid arrangement.

## 3. Visual system

- Near-black surfaces (`#080a0c` reference), bright primary text, cool grey secondary text.
- Warm gold selection (`#ffd166` reference), red HP, blue mana, green moves. Reuse established project icons; prototype art is illustrative.
- HP reference fill was strengthened to `#dc7772` / `#a44348`, with a light edge and numeric text. Preserve the hierarchy, not unmeasured exact gradient values.
- Room/output backgrounds are strongest at their upper-left text anchors and fade outward to the right and bottom. No box borders or uniform opaque rectangles in compact play.
  Since FEAT.266 (2026-11-12) every HUD ground fades from its screen corner toward the scene instead: the corner grounds of
  [the style guide](../current/ui-style.md) (`HudCorners`).
- Full transcript can have a substantially darker reading surface.
- Text and icons must remain readable over both bright and dark scenes. Increase the local backdrop before increasing the size of the entire component.
- State must have a word, icon, value or shape in addition to color. Selection and warnings sharing gold must remain distinguishable.
- Reduced-motion mode uses static replacement/fades, without upward travel. No continuous pulsing. Critical emphasis must not change frame geometry.
- Respect font scaling and keyboard focus indicators. Icons have accessible action/state names; tooltips are supplementary.

These colors are starting tokens from the approved palette; final component contrast and small-screen sizing remain implementation review work.

### Central palette settings

One palette service/theme resource owns semantic colors and opacities for all UI components: text, muted text, focus/selection, warnings, danger, resources, effect states, surfaces and outlines. Components request tokens instead of embedding their own palette literals. Developer views use the same theme.

Minimap tokens belong to the same settings system: terrain/water, road, wall, grid seam, names, service symbols, own/ghost/group markers, off-level tint and background. Map-specific adjustments can have their own settings group while sharing text/selection/state semantics. The selected palette remains the initial preset; save user overrides and support reset/preview.

A palette change refreshes existing controls and invalidates cached minimap tiles, so the whole interface updates together. Profile/session state and command behavior do not change with theme selection. Existing `HudStyle` is the starting point, but its constants and scattered component colors need conversion to configurable tokens.


## 4. Room information

Render room title, optional description, original occupant/object sentences and exits as a compact left-aligned MUME-style text flow. Preserve sentence order, wording and source line breaks. Do not insert decorative blank lines, paragraph margins, headings or generated status rows between room parts.

- A small details button opens a larger room-information window with description, metadata and further available details. Keep the compact room view intact. The title may share this action; details must not issue a game command implicitly.
- Write the exits in the standard textual MUME form provided by the source, with its known state notation and normal spacing. Do not substitute decorative direction pills or invent a second secret-exit heading. Retain separately supported known door details without implying they were part of server output.
- Keep room ID and Copy at the existing below-exits control anchor. Place the small details button beside that cluster. Resizing/font controls can open through a small settings affordance rather than add permanent prose lines. (FEAT.27, the user 2026-10-13: the number and the copy icon moved onto the title line, right of the name, before the details icon: `Name [light] [terrain] #123 [copy] [details]`.)
- City/lit/outside metadata consumes no additional row. Optional small symbols at the right of the existing title line may reveal meaning on hover/focus; otherwise show it in details.
- No controls on the far opposite edge. Do not show a separate `Secret` heading or a detached `Ctrl+T` label here.
- Secret names and entity actions require existing discovery/observation evidence. Map knowledge does not establish that a creature is currently visible.
- A completed room observation updates prose as one coherent snapshot. Correlate source text, room identity, contents and prompt; reject stale packets from a prior room/session.
- Entity selection must use measured text hit regions tied to safely correlated entities. Plain prose is preferable to clicking the wrong entity. Constant-height list hit testing cannot be reused for wrapped sentences.
- Preserve all content when crowded. Scroll overflow; on completed room entry, initially reveal the first creature after object clutter once. Subsequent user scrolling must not be reset by each packet.
- User-controlled normal height, font size and Autoresize persist per profile. With the new top anchor, autoresize grows **downward**, within a ceiling calculated from the recent-message area and viewport. This supersedes the earlier bottom-panel upward growth.
- When content shrinks, return gently to normal height. The old 450 ms pause / 950 ms shrink is a tuning starting point, not a required animation. Manual resizing takes precedence; reduced motion changes size directly.
- Unknown room ID, darkness and truncated observations must remain explicit. Do not fill missing observations with stale room contents.

## 5. Own character and group

### Own character

Keep the approved health hierarchy stable, move the frame slightly left and lengthen all resource tracks. Preserve the approximate vertical size; HP must be distinguishable at a glance in combat.

- Three segmented tracks: HP, mana, moves. No written `HP`, `MANA`, `MOVES` headings.
- HP has the strongest thickness/contrast and a current/max value when the source provides it.
- Mana/moves are thinner; values remain available in details and accessible labels.
- Segments are visual subdivisions of known resource values, not invented precision. Missing values show unknown, not zero.
- Critical HP uses a stronger edge/icon/value treatment. No resize or relocation during a fight.
- Watched long-term effects sit immediately below the bars, inside the portrait's bottom boundary. No extra row extending below the avatar. Overflow opens a complete list through `+N`.
- Preserve stable slots for watched Armour, Shield, Sanctuary and other user choices. A slot can be on, off, waiting, or unknown. Those states must not collapse into one dim icon.
- Existing explicit recast behavior may be retained with a clear action affordance. Viewing details must not accidentally cast. Waiting is not confirmed success.

### Group

Twenty-member study (archive: captures/hud-proposal-2026-10-09/world-marker-20.png (git tag docs-archive-2026-10-21))

- Group starts immediately to the right of own frame. Ordinary members retain the approved compact portraits and health rows.
- For a large group, use a compact roster; the desktop reference is four columns of five for twenty members.
- Stable order, with explicit optional user pinning. No automatic reordering by health during a fight.
- Preserve names, condition and meaningful current states. Numeric health only when actually supplied. Offline/stale/missing is not dead/full-health.
- Use fewer columns when width requires it; provide a bounded roster surface if all rows cannot fit. Never overlap the minimap or shrink names into unreadability. Show total/visible count and access to all members.
- One group member selected from the roster becomes the explicit ally target for relevant actions. Do not silently retarget a button while the player is pressing it.

## 6. Opponent marker

Attach one compact marker above the currently fought visible figure: name, categorical health word, small subdivisions, confirmed important states.

- Health vocabulary follows source data: Healthy, Fine, Hurt, Wounded, Bad, Awful, Dying. Seven category marks highlight the reported category. Unknown has no selected mark.
- The word is primary. Do not interpolate enemy HP, animate a smooth percentage decline, or treat `CharVitals.HP_WORDS` thresholds as measured opponent HP.
- Include confirmed Bashed, Blind, Stunned or Casting states when correctly attributed. A failed bash can leave the attacker on the ground; preserve actor/target distinction.
- Timed estimates cannot clear an authoritative condition as if recovery was observed. Expiry may make the state uncertain.
- Project from the actual figure anchor every frame; clamp or use a compact target-area fallback when offscreen, occluded or covered by HUD. Never expose an unseen entity's location.
- Room/session transitions clear stale associations. Duplicate display names require entity identity, not first text match.
- In the expanded reader, avoid drawing the marker over transcript text; the target summary remains accessible.

The HTML marker is schematic and fixed to a sample scene. Projection, occlusion, duplicate identities and fallback behavior are production work.

### Top strip

One strip at the top right edge, at window heights of 1080 and more no wider than the default minimap. Left to right, thin lines between the groups: music | capture, auto-examine | frames per second | ping and loss, link | report, settings. The toggles are icons whose state is seen in the icon and said in the tooltip. Each number field has one fixed width and is rewritten about once a second: average FPS with the frame time 99 of 100 frames stay under over the last 10 seconds, and ping with packet loss. Hovering a field explains its numbers with more data; a click keeps the same explanation open and updating (FEAT.781).

### Minimap and game time

![User’s minimap reference](../references/minimap-user-reference-2026-10-10.png)

Use the existing north-up tiled grid style shown in the supplied screenshot: muted terrain squares, blue water, tan roads, dark walls/doors, small service symbols, readable region/place names and a high-contrast own-position marker. This supersedes the schematic map illustration in the HTML study.

Preserve existing pan/zoom/recenter, level display, group/discovery rules, room interactions and **M to enlarge/restore**. The enlarged map uses the same palette and state, with its independent existing zoom behavior. Palette changes invalidate both compact and large-map cached tiles.

Place compact **MUME game time** inside the minimap, in its lower right corner, with the day's phase and a drawn moon showing its phase (dimmer below the horizon, absent while unknown); with the minimap off or the large map open it stands under the top strip at the right edge (FEAT.781). Avoid creating a new full-width HUD row. Reuse `src/runtime/session/world_clock.gd` and its MMapper/sun-event observations. Show exact-looking clock text only to the supported precision; indicate approximate time or unknown when the model lacks a reliable anchor. Do not display the computer’s local clock as game time, or issue periodic game commands to fetch it. More calendar/moon details can open through the clock affordance.

## 7. Log, full transcript and prompt input

### Exactly two visible modes

1. **Default play log:** semitransparent recent important messages flowing upward above input, with a fading outer edge. The user can resize its width and how far it reaches upward; no visible window border remains after adjustment.
2. **Full transcript:** Ctrl+T opens a much larger reading window, selects the complete retained output and focuses the shared command draft. Use most available width/height, with resize/selection/copy/scroll support.

Remove the tab strip in both modes for this increment. No Important/Full/Comms/System tabs and no text below the input. Classification may remain internal for preview priorities and future search, but is not another visible mode. Preserve old channel/history data through migration; do not discard it because the tabs disappeared.

### Retained output and default flow

The compact log and full reader project the same retained event stream. Keep source text and order; filtering/expiry affects the preview only. Unknown messages remain in Full and conservatively in the default log until understood.

- Direct tells, relevant narrates/group calls, gifts, important world transitions and critical/actionable events have priority. Routine fight spam is filtered only when confidently identified.
- Begin with about three visible one-line events; the resizable upward reach may show more. New events appear just above input and older events move up until they fade at the configured time/distance. Reduced motion replaces/fades without travel.
- Show sender/type/text, with ellipsis for long lines and a way to open the full text in the reader while retaining the draft.
- Proposed initial dwell: tells 12 seconds, narrates/ordinary events 8 seconds. Exact timings and animation remain tunable.
- Group repeated low-priority events under bursts. Narrates must not hide all direct tells. Show an unread cue within the log/input edge, never a new row below input.
- Do not accumulate an unbounded delayed preview queue. Expiry removes the preview, not retained history, and display alone does not establish that the user read a message.
- Group calls, effect bubbles and log references share event identity so Full does not duplicate one server event.

### Prompt and command row

Move the existing prompt mode flags back into the command row at the left of the text field, followed by the prompt separator:

```text
C R W > Enter to type command
```

This is a sample, not a fixed list of three modes. Preserve all supported flags, casing and observed states (including sneak/hidden when relevant). The existing `CharModes` / `ModeLetters` mapping supplies the meaning; do not infer new states from placeholder text. Unknown flags stay unknown. Flags may retain their existing deliberate toggle/detail affordances with clear hints and no optimistic state change.

Keep the thin line above input and make the input background darker than the flowing log. The input is the bottommost line of this component. No tab row, helper/footer text or detached mode/status text below it. Connection/error notices use the existing line above input or the retained log; long help/status goes into details/full reader.

The command line belongs to the log component; it never takes room-info space. Compact and full modes share one draft/caret/history service. Preserve legacy per-channel command histories during consolidation. Input placeholder is `Enter to type command` when play focus is outside the field.

### Keyboard and focus contract

| Starting state | Input | Result |
|---|---|---|
| Play, no text field focused | Enter | Focus command input; send nothing |
| Command input focused | Enter | Submit once; keep editing; preserve supported empty-command behavior |
| Compact command input | Escape | Release to play; retain unsent draft/caret |
| Play or compact typing | Ctrl+T | Open full reader, clear secondary restrictions, focus the same draft |
| Full reader | Ctrl+T | Keep open, show complete output and focus input; no toggle/send |
| Full reader, including input | Escape | Close reader and release focus in one consumed press |
| Child dialog/menu owns focus | Escape | Close child first |
| Login/modal text entry | Gameplay key | No game-action dispatch through the HUD |
| Play | M | Toggle enlarged minimap through existing logic |
| Command/modal text input | M | Type normally; do not open map |

Printable characters/editor shortcuts belong to the focused text field. The gameplay extension must explicitly define F/keypad behavior during command entry. Existing `FightKeys` allows unconsumed F keys while typing; preserve or expose that per-profile policy rather than changing it accidentally. Modal text input always wins.

### Full reader

Use a substantially larger dark reading surface than the prior study's partial-width pane. The exact inset/coverage follows screen constraints; this mode prioritizes reading over seeing the whole HUD. Preserve scroll position when viewing older lines, original text, selection/copy and draft on closing. Escape must not also move the camera. Keep at least the existing 1,000-line per-view and 100-command-history capacities through migration. Persistent logging/export policy is separate from these two display modes.

## 8. Effects and notices

The whole stream sits at the screen’s right edge and is **right-aligned**, including short labels, icon/text rows and overflow counts. Its fading backdrop is strongest at the right text anchor and fades left/down. Reserve space above the lower-right stats/actions area; growth must not cover those controls.

Three presentations share one state/event model:

1. **Maintained state** below own bars: stable watched spell slots and overflow.
2. **Upper right-hand change stream**: frameless icon bubbles with short right-aligned text. Loss of Armour/Shield/Sanctuary has stronger size/contrast than a routine gain/refresh. Group repeated refreshes; avoid a permanently growing stack.
3. **Lower ongoing-state section**, using smaller right-aligned text below the change stream: bleeding, wounds, blind, poison, hunger/thirst, exhaustion and other states only when supported. Remain visible until cleared or marked uncertain.

Use verbs: `Shield lost`, `Strength refreshed`, `Bleeding`, not an unexplained icon alone. Suggested initial change lifetime is 6 seconds, critical loss 10 seconds; persistent missing watched spells remain visible in their own slots. Timing is tunable.

A `stats` response can reconcile state, but should not generate an entire new burst of “gained” messages on every request. Initial sync/reconnect is a snapshot, not dozens of new events. Distinguish observed onset, refresh, absence, stale and unknown. Do not infer hunger cleared because its notification faded.

Store source, actor, observation time and confidence/freshness. Use authoritative affects packages first where available, then explicit text/stat evidence. Deduplicate parallel package/text observations. No fabricated countdowns. Optional elapsed time is labeled `observed … ago`; an estimate is explicitly an estimate.

Action feedback is a separate short line near the quick/action area. It explains refusals or pending commands without competing with chat or becoming a second combat log.

## 9. Action slots, target and door

### Twelve skill slots

- Twelve square icon-only cells in a self-contained lower-middle skill block. Remove the continuous bottom/status bar. No visible `F1…F12` labels; action and actual shortcut appear on hover/focus and in the editor. The block occupies only its own cell area.
- Click an assigned icon to use its action. Click an empty slot to choose an existing supported action. A separate edit affordance changes an occupied slot, so a combat click cannot open an editor unexpectedly.
- The action chooser displays name, icon, target policy, actual command/skill where useful, and shortcut conflict. Assignment is persistent per profile.
- Keep slot order stable. User bindings may use more than twelve actions; these are favorites, not a limit on the command library.
- Resolve one explicit target/door at activation, then keep that identity through dispatch. A target disappearing between pointer-down and activation cancels with feedback rather than substituting a different creature.
- Known blocking states use existing `ActionModel` feedback and override semantics. Unknown capability is not a fabricated hard block. Flee retains its existing always-send behavior.
- Click and key use the same action dispatcher. Never send twice due to competing widget and input handlers.

The study's example assignments are illustrative. Personal compatibility needs F4 `bash dis <target>`, F7 unlock and F8 lock in its base profile; spell profiles replace some slots. Do not overwrite an existing player's bindings on upgrade.

### Target, quick actions, door

Reuse target selection, ally selection, existing door commands and action ranking logic where appropriate. Keep **target and door together in the selected-variable row above the action/skill cluster**, with other selected variables such as casting effort/containers as useful. Each can open its selector/details. A selected door includes direction/name/status when known and access to explicit door actions. The gameplay extension adds the second saved door and observed temporary door without silently changing current selection.

Quick actions can offer explicit service actions such as Rent at a confirmed innkeeper or Practice at a confirmed guild, with availability evidence. Many interactions and alias workflows can be presented here, reducing the need to remember their text. They invoke the same action/alias catalogue as typing, favorites and keys, so user customization remains shared.

Provide assignable bindings for the visible quick-action positions and/or stable named actions, with the actual binding shown in hints/settings. Do not steal an existing personal shortcut. Preserve the displayed action/target during a press. Placement above the skill block is provisional; compare it with placement beside the selected-variable row in the next visual pass. The user has not settled its geometry.

**Combat proposal constraint:** the existing ranked `SmartPanel` is not blanket evidence that output-driven action selection is suitable for MUME PvP. [Rules Actions](https://docs.mume.org/wiki/pages/Rules_Actions) explicitly includes output-driven key rebinding that needs a confirming keypress. For the first implementation, combat actions retain stable user-selected meanings/targets; reactive output is presented as state/alerts. Context-dependent combat recommendations and auto-selected rescue targets require a separate rules/behavior review before expansion. This is an implementation boundary discovered during the gameplay study, not a claim that every manual command macro is prohibited.

### Advanced stats and action access — lower right

A separate semitransparent cluster is anchored to the bottom right. All entries and button strips align to the same **right edge**; use stable value widths so changing numbers/modes do not shift neighbors.

```text
                      OB 60 · DB 42 · PB 55
               Mood · Alertness · Spellcasting
                 [equipment / alias state buttons]
                 [Account Inventory Info Trade/Prac …]
```

- First row: OB, DB, PB. Reserve room for values above 200 and show unknown distinctly.
- Second row: Mood, Alertness, Spellcasting, in that order. Reuse existing mode-selection/details behavior; a requested mode is waiting until confirmed.
- Next one or two compact button strips: user alias/action favorites with supported state, e.g. selected weapon or equipment swap. Distinguish selected preset, requested change, confirmed equipped item and unknown state. Executing an alias is not confirmation that its equipment changes succeeded. Generic macros without observable state show action/pending/refusal feedback, not a fabricated toggle.
- Lowest strip: shortcuts to Account, Inventory, Info, Trading, Inn and Guild. These invoke existing system/window handlers; contextual availability determines shop, inn and guild actions (each is off where the room has none). Overflow opens a compact menu rather than an ever-wider strip.
- Each system function needs a defined destination: its dedicated window where supported, or the full reader for a large text response. Opening a service view must not silently submit unrelated game actions. Exact window contracts belong to the separate system-navigation specification.

These controls replace the previous footer utility/stat text. Keep persistent modes in their designated places: prompt flags with input, selected variables above skills, combat stats/modes lower right.

### Menu and developer access

Developer features are hidden by default behind an explicit menu switch. Convenient component-specific developer details may be reached through an extra click/menu action while the switch is on. Ordinary gameplay controls should not permanently show inspectors, parser traces, IDs beyond the requested room ID, capture/debug controls or editor actions.

Settings › Developer and `MenuRegistry`/`KeyMap` gating provide the mechanism to reuse. Gating applies to developer shortcuts as well as visible menu entries. Palette/layout state remains shared with developer tools.

Define the top-level menu, window destinations and advanced tools in the [separate navigation specification](hud-navigation.md), currently an initial outline. A top-edge menubar revealed on pointer approach is a candidate, not a settled requirement. If adopted, it must stay open while a menu is active, support an explicit keyboard/button route and avoid activation during normal world interaction. Provide a visible small menu affordance or equivalent access when hidden; hover cannot be the sole route.

## 10. Data and implementation seams

Reuse session models; keep layout controls from becoming a second parser or command interpreter.

| Existing area | V1 change / reuse |
|---|---|
| `src/runtime/hud/hud.gd` | Independent anchored regions; remove continuous bottom bar; reader expansion independent of room |
| `src/runtime/hud/hud_style.gd`, `minimap.gd` | Configurable shared palette tokens, live refresh/cache invalidation and screenshot map style |
| `src/runtime/session/world_clock.gd` | Game time/precision near minimap; reuse existing observations |
| `src/runtime/hud/stats_bar.gd`, `mode_letters.gd` | Lower-right stats rows; move prompt mode flags inline with input |
| `src/runtime/app/main_menu.gd`, `src/runtime/hud/menu_registry.gd` | Developer gate and separate navigation/window specification |
| `src/runtime/hud/info_bar.gd`, `room_list.gd` | Room prose, measured wrapping/selection, exits and left-anchored controls |
| `src/runtime/hud/unit_frame.gd`, `group_frames.gd` | Resource hierarchy, stable effect slots, ordinary/large roster layouts |
| `src/runtime/session/group_view.gd` | Who of the group is shown and how (FEAT.492), the one owner the frames read |
| `src/runtime/bodies/nameplate.gd`, `src/runtime/hud/target_bar.gd` | World opponent marker and explicit target fallback |
| `src/runtime/session/char_vitals.gd`, `combat_feed.gd`, `char_affects.gd` | Existing observed state; preserve attribution and freshness |
| `src/runtime/hud/effects_strip.gd`, `effect_bubbles.gd` | Single effect state presented as persistent slots and transient changes |
| `src/runtime/features/console_panel.gd`, `transcript_filter.gd` | Retained stream/views, two log modes without tabs, resizable preview, reader state and shared draft |
| `src/runtime/hud/floating_messages.gd`, `group_calls.gd`, `action_notice.gd` | Route existing tells/calls/notices through shared event identity |
| `src/runtime/app/input_controller.gd`, `src/runtime/hud/input_bindings.gd`, `fight_keys.gd` | Explicit input contexts, one consumed event, profile-compatible dispatch |
| `src/runtime/hud/action_buttons.gd`, `smart_panel.gd`, `quick_strip.gd`, `door_row.gd` | Reuse action execution; new layout and twelve-slot assignment |
| `src/runtime/session/action_model.gd` | Existing capability/refusal/override model; no autonomous sends |
| `src/runtime/app/session_controller.gd` | Keep the existing session ownership and command/login routing |
| `src/runtime/profile/profile_store.gd` | Versioned layout/view/slot preferences and later gameplay overlays |

Conceptual event record: ID, session/room generation, received order/time, original text, type, sender/actor/target if known, importance, source/freshness, optional observed state delta. UI preview lifetime and reader unread state are separate from the event itself. Structured events and text are correlated conservatively; uncorrelated text is retained.

Persist palette preset/overrides, layout scale, normal room dimensions/font/autoresize, log width/upward reach, reader geometry, roster preference, watched effects and skill/quick-action assignments. Restore developer mode only according to an explicit local preference; new users default off. Persist profile configuration separately from live observations. Clear stale effect/target/door evidence on session changes; saved selectors can remain as selectors, visibly unresolved.

## 11. Responsive behavior

The HTML's narrow layout is a study, not an approved mobile design. Desktop sizing is the first target.

- Compute usable widths after UI/font scale. Reserve minimap and own HP before laying out group columns.
- When the top band cannot fit, wrap the group into a bounded region; reduce decorative portraits before shrinking vital text. Room prose remains upper left and minimap upper right.
- If room and own frame cannot sit side by side, place own frame directly below the room header/shortened room region, with a strict room height ceiling. No offscreen command input.
- Log/input keep their left anchor and input remains the last row. Skill cells can wrap into a compact block; selected target/door stay together above it. Lower-right stats/buttons use bounded rows/overflow instead of colliding with input.
- The large roster must not cover input, effect alerts or every available world interaction area.
- UI scale and larger text must be reviewable at 1440×880 and 1280×720; smaller supported sizes need a defined fallback before release. Exact breakpoints follow measured component minima.

## 12. Delivery order and completion criteria

### A. Layout foundation

Shared palette and anchors/backdrops, longer own bars, compact MUME-like room at upper left, group across top, screenshot-style minimap/time, independent skill block and lower-right stats/actions. Preserve session data and working commands.

### B. Transcript/input

Shared draft/history, two log modes, upward-flow/resizable preview, inline prompt flags, large full reader and focus consumption. Original text remains recoverable during bursts.

### C. State presentation

Observed opponent marker, effect changes vs persistent state, large group and overflow behavior. Resolve duplicate identifiers and stale sources before enabling entity actions.

### D. Action surface

Twelve persistent square skill cells, target/door variables together, bound quick actions, alias/state buttons and system-window access. Reuse existing dispatcher and refusal handling; define navigation separately.

### E. Gameplay extension

Implement the shared command library, profile overlays, target/door memory and compatibility report described in the Powwow study. Port manual workflows and observational helpers before optional dynamic scripting.

Future acceptance scenarios (requirements for implementation review; not executed for this document):

- Calm room and crowded room, bright/dark scene, room change with delayed old packets, unknown/dark room.
- Own HP remains conspicuous at scale; missing resource data is never rendered as zero.
- Two-member and twenty-member groups; stale member, long names and rapid health changes without reorder.
- Enter, submit, Escape, Ctrl+T, repeated Ctrl+T, child modal, selection/copy, retained draft and old scroll position; no tabs/text below input.
- Fight spam plus simultaneous tell/narrate/gift/sunrise; all original lines in Full, no double echo, direct tells remain accessible.
- Shield loss, refresh, stat reconciliation, reconnect, ambiguous recovery and unknown duration.
- Enemy Hurt/Bashed changes, failed bash attribution, invisible/offscreen target, duplicate names, disappearing target at click.
- Key and click invoke exactly one same action; profile assignments survive restart; shortcut conflicts are visible.
- Palette change refreshes every visible component and both minimap sizes without stale cached colors.
- Prompt flags preserve observed state; M toggles map only in play; game clock distinguishes known/approximate/unknown.
- Developer mode hides tools and disables their shortcuts when off; developer access remains possible through explicit settings.
- Right-aligned effects/stats, long modes/numeric values, alias-state uncertainty and button overflow without overlap.
- UI scaling, reduced motion, keyboard focus and minimum viewport without overlap or inaccessible controls.

No Godot implementation or automated tests were added/run for this specification. Earlier captures are illustrative HTML and do not yet show this revision; the supplied minimap screenshot is a visual reference.

## 13. Decisions left for gameplay implementation

- Exact default/profile policy for F/keypad keys during command entry.
- Personal door-swap Tab versus the current Indemma target-cycle Tab; preserve named profiles rather than silently choosing one.
- Profile load order for optional mapper/character fragments; user confirmed using all character profiles, not one universal configuration.
- Naming/creation of a warrior profile: the supplied directory has no file literally named `warrior`; base bash bindings and several character fragments cover that play style.
- Exact preview timing/upward reach, own-frame width/shift, skill row/grid arrangement, quick-action placement, roster threshold and small-window breakpoints.
- Separate navigation/window specification and whether to adopt a top-edge reveal menubar.
- Supported alias language subset and explicit migration disposition for every definition.

The approved visual layout does not depend on resolving every later alias syntax detail.

## 14. Spell, skill and effect artwork / evidence supplement

See effect observation contracts and config patterns (archive: artwork/effects-catalogue.md (git tag docs-archive-2026-10-21)), icon gallery (archive: artwork/icon-gallery.html (git tag docs-archive-2026-10-21)) and `assets/ui/generated/v1/catalogue.json`. Base artwork is shared between action buttons and effect presentation. Subject, gained/refreshed/lost phase and confidence use runtime overlays with shared palette tokens.

- Own Armour/Shield/Sanctuary loss, disabling conditions and severe bleeding use the prominent effects tier.
- An observed refresh is a brief notice; it updates one effect slot instead of duplicating it.
- Needs and less urgent state changes use the smaller lower tier. The lasting state remains available after its notice fades.
- Ally/enemy status requires attributed observations; spell attempts and group HP do not establish buffs. A failed bash can floor the attacker.
- Black breath and Fear are immediate events in local help. Healing is a result, not a lasting buff. Character, item and room effects are distinct.
- Display supplied duration when available. Otherwise show elapsed/uncertain information; keep the config's blind countdown explicitly estimated.
- Passive skill artwork is for character/practice/details screens. Legacy config-only abilities require confirmation before becoming MUME actions.

The generated library is concept artwork for implementation; generation progress is recorded per entry and assets require review at their actual HUD size.
