---
id: "FEAT.780"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "each key of the table runs its command and none is bound twice in one context"}
topic_plan: "self"
fast_check: "client_bindings_smoke"
deep_check: "quick gate --landing"
implementers: ["333f306f-9918-54fe-9f00-ff4494fc2541"]
landed: "2ab0f921479c 2026-12-25"
landed_work: "11e5480c2f7c"
review: {"reviewer": "indemma-reviewer-FEAT780", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "2ab0f921479c", "verdict": "land", "check": ["client_bindings_smoke", "test_default_bindings.py"], "source": "reviewer report to the launching session: LAND; notes on ADR 0556 attribution, Ctrl+T migration, mood pill wording", "topic": {}, "recorded_by": "333f306f-9918-54fe-9f00-ff4494fc2541", "landed": "2ab0f921479c 2026-12-25"}
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.780 — Shipped keys: left hand for critical, right for calm; non-keypad twins for keypad actions
## Goal and scope

Request: the user, 2026-12-25, in the chat (verbatim, in order):
> We need duplicating keys on keypad and without keypad. So, where is look? -> L. Open communiation tag -> N. How do you set target?  -> Y and Z  (opens prompt). How do you set a door? -> X (opens prompt). How do you group-tell? -> G (opens prompt). How do you reply? -> R (opens prompt). How do you stat? -> Caps lock and hold caps lock (is this doable?)  (stat panel). hit, bash, flee - this are all normal F1 or other special keys. The actions above are normal operations everyone needs. Ok, swap mood: wimpy -> aggressive and back on H. Swap spellcasting on J. Change the default settings to this. Check for duplicates and overlapping keys.

> Ok, narrate may stay, use C for comms. Ok, lets not do caps lock for default keys. C is score. O is then comms. Right sight of the keyboard should be for the things needed in calm situations. left side for critical. How about the button, the one left of 123. Is it bindable as a button, not as a symbol? because it differs in different layout, so i need to catch the physical button. that one for stat

> exits - should be Z then and Y for target

> Kill should be F1 for every setup. For moods make it like that: H and J switch between aggressive and wimpy, and quick and normal. And ctrl+H and ctrl+J switches on the whole list or cycles through the whole list. alertness is used rarely. pick, break door, block - char settings need to add this. and users themself. This are the basic global keys, they work in map map view. When user enters transcript or log and text input, this is where his own aliases rule

Outcome: the shipped bindings (data/config/system/keys.txt) become:

| Key | Command |
|---|---|
| L | look |
| C | score |
| O | #comms |
| N | narrate prompt, unchanged |
| Y | target prompt (#prompt -value=$target) |
| Z | #peek exits |
| X | door prompt (#prompt -value=$door) |
| Shift+X | #var door=exit |
| F1 | kill $target (was hit $target; hit gets no key) |
| Shift+F | escape |
| H | swap mood wimpy/aggressive, as one click on the mood pill does |
| J | swap casting quick/normal, as one click on the casting cell does |
| Ctrl+H | #cycle mood |
| Ctrl+J | #cycle cast |
| physical key left of 1 (QuoteLeft position) | #peek stat, hold as Keypad Enter |
| Ctrl+T, Ctrl+D, Ctrl+M | removed (Y, X and Ctrl+H replace them) |

Class starters (data/config/templates/characters/): mage gets F10=cast 'break door' $door and F12=cast 'block door' $door;
scout gets Alt+F11=pick $door (the user's own powwow keys). Existing character files are not touched. Alertness keeps no key.

Unchanged: R, T, G, F, keypad bindings, Alt+P, Ctrl+W, Ctrl+L, F2 to F4 of the class starters. No Caps Lock binding.
Shift+F, Shift+X, removing Ctrl+T/D/M and the starters' key choice are Claude's picks under the user's left/right rule, told to the user.

Constraints: ADR 0483 (every key a rebindable binding; no key that types a character acts while typing). Its items 9 and 11
change: a new ADR records these keys, the user's words and the left = critical, right = calm rule.
The key left of 1 is matched by physical position, whatever the layout prints on it, and never acts while typing.
A player's own files still win over the shipped ones.

Fact and owner: input.binding (InputBindings); find others with `tools/facts.py who`.

## Acceptance

- Each row of the table: pressing the key in play runs that command; the removed keys run nothing.
- On a layout where the key left of 1 types another symbol, it still shows stat while held; typed in the command line it types its symbol.
- H and J send what a click on the mood pill and casting cell send, with the same refusal rules.
- With Y and X, the prompt opens with the current value and typing replaces it (report if it appends instead).
- The plain-letter keys act in the map view only. With the command line, the Log or the transcript taking text, a letter
  types and the player's own aliases rule; verify the Log and transcript modes and report what they do today.
- No key is bound twice in one context; a rule test holds it.
- keys.txt comments, the keys window, the player guide and the newcomer guide's page texts name the keys as shipped. Guide pictures are not redrawn here.

## Validation

client_bindings_smoke
fight_keys_smoke

## Independent review 2026-12-25 · 2ab0f921479c · indemma-reviewer-FEAT780

- reviewer: indemma-reviewer-FEAT780
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 2ab0f921479c
- verdict: land
- check: client_bindings_smoke, test_default_bindings.py
- source: reviewer report to the launching session: LAND; notes on ADR 0556 attribution, Ctrl+T migration, mood pill wording
- recorded_by: 333f306f-9918-54fe-9f00-ff4494fc2541

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
