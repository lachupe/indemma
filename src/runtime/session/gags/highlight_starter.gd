class_name HighlightStarter
extends RefCounted

# What a new highlights.txt holds (FEAT.43; HighlightList.new_file_text()): its commented header and the starter
# Highlights, taken from the user's Powwow setup (the powwow folder beside the checkout: `m`'s #mark lines; pow/elestir.pow,
# pow/condition.pow and pow/doors.pow, whose #action ... #print lines re-coloured or announced these lines). Powwow's
# `&` and `$1` became `*` and `%w`; its colours went to HighlightRule.PALETTE's muted ones by the same names. The
# notice (level 3) only for the few lines not to be missed: PANIC, being bashed, poison. A tell glows (pulse) but has
# no notice: it floats above the action bar already (FloatingMessages; FIX.698, the user: "Leave only the lower one"). Kept here rather than
# as a data file because the export takes only data/*.json.

const TEXT: String = """# Highlights: lines drawn louder in the Log (the Transcript is not touched). One rule per line, as in gags.txt,
# then " => " and the style:
#   RULE => [PART:] COLOUR [bold] [pulse | notice]
#   PART    $1 (the first placeholder), a word of the rule, or nothing for the whole line
#   COLOUR  green red yellow blue magenta cyan white orange
#   pulse   the Log line also glows for a moment; notice: and a short notice beside your frame
# The first rule matching a line wins. [group] starts a group; groups are switched on and off in the Log & Transcript settings (FEAT.57).
# The starter rules below come from a Powwow setup (#mark and #print lines); change them freely.

[tells]
* tells you * => green bold pulse

[danger]
PANIC! * => blue bold notice
* sends you sprawling with a powerful bash. => red bold notice
*You suddenly feel a terrible headache!* => red bold notice
*Your body turns numb as the poison speeds to your brain!* => red bold notice
*The venom enters your body!* => red bold notice
* passes dangerously close to your hiding place. => cyan pulse
Alert: paranoid. => red bold pulse

[bash]
* sends * sprawling with a powerful bash. => $2: yellow
You dodge a bash from * => green
* avoids being bashed by * => yellow
Your head stops stinging. => yellow bold
* seems to have recovered * => yellow bold

[poison]
* is shaken with spasm as the venom enters * => cyan bold
*'s body turns numb as the poison speeds to * => cyan bold

[links]
* has lost * link. => red bold
* has reconnected. => green bold
*linkless* => linkless: yellow bold

[condition]
* is in awful condition. => awful: yellow bold
* is in very bad shape. => very bad: red bold
* looks pretty hurt. => hurt: magenta
* has some big nasty scratches. => scratches: blue
* is in an excellent condition. => excellent: bold
*incapacitated* => incapacitated: magenta bold

[aura]
Traces of *red tones form the aura of this place. => red
Traces of *white tones form the aura of this place. => white bold

[corpses]
*The corpse of * => cyan
A shadow slowly rises above the corpse * => magenta bold

[doors]
The %w seems to be closed* => $1: cyan bold
The %w is closed* => $1: cyan bold
The %w is open* => $1: yellow bold
The %w closes quietly. => $1: cyan bold
The %w is opened from the other side* => $1: yellow bold
* opens the %w. => $2: yellow bold
* closes the %w. => $2: cyan bold
* unlocks the %w. => $2: yellow bold
* locks the %w. => $2: cyan bold
* skillfully picks the lock of the %w. => $2: yellow bold
You skillfully discover a hidden %w. => $1: cyan bold

[senses]
You feel a hidden presence. => yellow
You smell blood. => yellow
The air is filled with electricity, something strange is happening. => yellow pulse
"""
