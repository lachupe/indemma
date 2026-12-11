#!/usr/bin/env python3
"""Pictures a 3D model is made from (Tripo Studio by hand, or tripo.py image3d): the frame each body kind is drawn in,
the prompt for a mob (its brief's look and MUME's own words inside that frame), and the checks a picture must pass
before it goes to Tripo. bulk_images.py uses it with `export --frame model`.

The user, 2026-10-27, after the player bodies' short arms: "We also need a proof-reading check of the images. This
short arms, long legs disaster wasn't good." What image-to-3D wants, from Tripo's and others' advice (the session of
2026-10-27): one whole subject on a plain flat background, even light, nothing cut off, filling most of the frame,
limbs clear of the body (a T-pose or A-pose for anything rigged), no props; a wide figure on a tall canvas comes back
squeezed. And from FEAT.110: a square canvas and the span said in words, or the arms come back short.

    python3 tools/images/model_frames.py prompt mob:grey-wolf        the prompt a mob would get
    python3 tools/images/model_frames.py check FILE KIND              the automatic checks of one picture

The checks (check()) measure the figure against the background, as player_bodies.py's proportions do: refused when it
touches an edge (cut off), when the background is not flat, or a biped's fingertip span is under SPAN_FLOOR of its
height; noted when it fills too little, or more than one figure stands apart. What no measure sees (the number of legs,
long legs, a wrong head) is the visual review's (bulk_images.py review).
"""
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, where store_paths is
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))  # the project, for the package bake
from bake.shared.paths import ROOT  # noqa: E402
MOBS = os.path.join(ROOT, "data", "mobs", "mobs.json")
MUMEDB = os.path.join(ROOT, "data", "imports", "mumedb", "mobs.jsonl.gz")

## Every frame's common ground: what image-to-3D needs from any picture (docs/references/tripo-pictures-2026-10-27.md).
COMMON = ("One single subject, the whole body from end to end inside the square picture, filling most of it (about three "
          "quarters of its width or height) with a clear margin on every side, nothing cut off. A plain flat light grey "
          "background, no ground, no cast shadow, no scenery, nothing else in the picture, no text. Even soft light from "
          "the front, no strong shadows, no rim light, no glow. Little perspective, as an orthographic view. A realistic, "
          "finely detailed 3D game model in Middle-earth's own sober tone, as Tolkien wrote it: muted natural earthy "
          "colours, matte, not cartoonish, not glossy, true natural proportions. A clean picture: crisp edges, no "
          "blur, no noise, no watermark, no border or frame, no extra, missing or doubled limbs, heads or tails.")
## The frame of each body kind: how it stands, from where it is seen, and the rig to choose in Tripo for its model.
## Every canvas is square: all our Tripo jobs were, long and flat bodies too, and the tall one shortened the arms.
SIZE = "1024x1024"
FRAMES = {
    "quadruped": {
        "rig": "quadruped",
        "text": ("A single full-body {what} standing square on exactly four legs in a calm neutral stance, head level and "
                 "mouth closed. {view} Each of the four legs straight, clearly apart from the others, none hidden behind "
                 "another; the tail hanging free, clear of the legs and body. No saddle, bridle or harness unless the "
                 "animal's description below says it carries one."),
        "view": ("Seen from the front three-quarters and slightly from above, so the head, the full length of the body "
                 "and all four legs show."),
    },
    "many_legs": {
        "rig": "octopod (eight legs) or hexapod (six)",
        "text": ("A single full-body {what} standing on all its {legs} legs. {view} All legs spread out evenly, each "
                 "clearly apart from the others and from the body, none folded under it."),
        "view": "Seen from the front three-quarters and from above at about thirty degrees, so the body and every leg show.",
    },
    "bird": {
        "rig": "avian",
        "text": ("A single full-body {what} standing upright on both feet, wings folded against the body, head level, "
                 "tail clear, both legs and feet showing. {view}"),
        "view": "Seen from the front three-quarters and slightly from above.",
    },
    "flying_bird": {
        "rig": "avian",
        "text": ("A single full-body {what} in flight with its wings spread wide and flat to both sides at full length, "
                 "every flight feather showing, legs tucked under the body, head level. {view}"),
        "view": "Seen from above, looking down on its back and its spread wings.",
    },
    "serpent": {
        "rig": "serpentine",
        "text": ("A single full-body {what} lying stretched out in one loose gentle curve, the whole length from head to "
                 "tail showing, no coil hiding another, head slightly raised. {view}"),
        "view": "Seen from above at about forty-five degrees.",
    },
    "biped": {
        "rig": "biped (rig v3.0 for finger bones)",
        "text": ("A single full-body {what} from head to feet in a T-pose, arms straight out to the sides at shoulder "
                 "height, the arms full length: from fingertip to fingertip as wide as the figure is tall. The whole "
                 "figure, both hands included, fits inside the square picture with a margin; never shorten the arms to "
                 "fit. {view} Legs slightly apart, true adult proportions: the head about one seventh of the "
                 "height, the legs about half of it. Both hands open and empty, fingers apart, each hand in true "
                 "proportion to the body (about as long as the face), with four fingers and a thumb; both feet whole. "
                 "No weapon, no shield, "
                 "nothing held; worn armour, clothes and anything carried on the back may show. A cloak or robe may hang "
                 "to the knees at most, so the legs read."),
        "view": "Facing the viewer.",
    },
}
## How many legs a many-legged kind has, said in its frame (Tripo's advice: state the limbs).
LEGS = {"spider": "eight", "crab": "ten", "insect": "six", "beetle": "six", "crawler": "many"}
## Several pictures of one creature for Tripo's multi-view (the user, 2026-10-27: "for very complex mobs, we have a
## possibility to use several images"): the first view is the front, drawn in full; each further one is the very same
## creature with only the camera moved, asked in the same run so the app keeps it (bulk_images.py export --views).
VIEWS = {
    "front": "Seen straight from the front, at the creature's own eye level.",
    "left": "Seen from its left side, in profile, at the same height and distance as the front view.",
    "right": "Seen from its right side, in profile, at the same height and distance as the front view.",
    "back": "Seen straight from behind, at the same height and distance as the front view.",
    "back34": "Seen from behind and to one side (a back three-quarter view), at the same height and distance as the front view.",
}
SAME_AS = ("The very same creature as in picture {n} ({file}): identical body, proportions, colours, markings and "
           "details, the same stance, the same size and place in the picture and the same canvas; only the camera has "
           "moved.")
## The figure's height in the views of one creature may differ by this share at most (the same scale asked).
VIEW_SLACK = 0.06
## Words of a brief's look that set a pose, which the frame's neutral stance overrules.
POSE = re.compile(r"\b(snarl|snarls|snarling|head low|crouch|crouches|crouching|sniff|sniffing|leap|leaping|run|runs|"
                  r"running|rears|rearing|hiding|as if|stares|staring|glares|bares|charging|lunging|poised|ready to|spring|head-low|"
                  r"stands low|stands patiently|waiting|patiently|grazing|watching|prowls|prowling|stamping|alert and|leaning|"
                  r"leans|walks|walking|drifts|drifting|sits|sitting|seated|kneels|kneeling)\b", re.I)
## Which frame a brief's archetype takes; anything not named here stands as a biped.
KIND_OF = {
    "quadruped": ["horse", "pony", "wolf", "warg", "dog", "fox", "deer", "stag", "boar", "bear", "bigcat", "cattle",
                  "sheep", "goat", "rodent", "smallbeast", "lizard", "beast", "dragon"],
    "many_legs": ["spider", "crawler", "insect", "beetle", "crab"],
    "bird": ["fowl", "songbird", "crow", "waterfowl"],
    "flying_bird": ["bird", "bat", "eagle"],
    "serpent": ["snake", "serpent", "worm", "eel"],
}
## A brief's look sentence about the model rather than the creature ("Keep the pack wolf, with a cool tint.").
NOT_LOOK = re.compile(r"\b(keep|kept|existing|model|tripo|meshy|quaternius|lowworld|the pack|pack body|stand-in|silhouette|client|retextur\w*|"
                      r"archetype|tint|reuse|variant|low-poly|recolou?red|today's)\b|\bbody\b.*\bfits\b", re.I)
## A look sentence that tells the modeller what to do with a body (FEAT.110's briefs: "Retint the goblin archer...",
## "Swap the goblin body for...", "On top of the stone troll, add...", "Scale the ..."), not how the creature looks.
INSTRUCTION = re.compile(r"^(?:retint|recolou?r|swap|scale|make it|make the|it should|on top of|add |give it|use |keep |"
                         r"replace|reuse|tint)", re.I)
## Words for something held in the hands: a weapon or tool is its own model in the game (WeaponProps), so the body is
## drawn with empty hands and such a clause is dropped from the look (orcs-trolls-1, 2026-10-27).
HELD = re.compile(r"[,;]?\s*(?:and\s+)?(?:it |he |she )?(?:holds?|holding|carr(?:y|ies|ying)|grips?|gripping|draws?|drawing|"
                  r"wields?|wielding|bears?|brandish(?:es)?|clutch(?:es)?|swings?|armed)\b[^.;]*", re.I)
## The start of a look sentence that names the model to change ("The pack Donkey made stockier", "The stag body, scaled
## up to", "Use the pack Cow body, made larger and heavier, as a wild ox:"), which gives way to the creature's name.
MODEL_SUBJECT = re.compile(r"^(?:use |keep )?(?:the |today's )?(?:pack )?[\w-]+(?: body)?,? (?:made|scaled)( up)?(?: to)?\b",
                           re.I)
## A biped's T-pose picture whose fingertip span is less than this share of the figure's height has its arms short.
SPAN_FLOOR = 0.92
## The least margin, as a share of the canvas's side, between the figure and every edge.
MARGIN = 0.015
## How much of the canvas the figure's box should cover at least, and the least share of the height it should take.
FILL_AREA = 0.18
FILL_SIDE = 0.60
## How far a background pixel may stand from the background's colour, and how much of the edge may do so.
BACKGROUND_DIFF = 40
BACKGROUND_SPREAD = 0.04


def kind_of(archetype):
    for kind, names in KIND_OF.items():
        if archetype in names:
            return kind
    return "biped"


def mobs():
    return json.load(open(MOBS, encoding="utf-8"))["mobs"]


def words_of(key, database=None):
    """MUME's own description of the creature `key`: this client's examine first, then MumeDB's, without the condition
    and equipment lines that follow it. "" for none."""
    entry = (database or mobs()).get(key, {})
    sources = entry.get("sources", {})
    for source in ("examined", "mumedb"):
        for fact in sources.get(source, []):
            text = str(fact.get("description", "")) if isinstance(fact, dict) else ""
            if text.strip():
                return clean_words(text)
    return ""


def clean_words(text):
    kept = []
    for line in text.splitlines():
        if re.search(r"\b(is in|looks|has) [a-z ]*(condition|hurt|wounds)\b|\bis using:|^<|^\s*$", line, re.I):
            if kept and re.search(r"condition|is using:", line, re.I):
                break
            continue
        kept.append(line.strip())
    return " ".join(" ".join(kept).split())


def look_of(brief, what="creature"):
    """The brief's words about how the creature looks, without its words about which model to take or how it stands:
    a sentence that names a model before a colon keeps what follows it, one that starts from a model ("The pack
    Donkey made stockier") starts from the creature instead, and any other sentence about a model or a pose goes."""
    kept = []
    for sentence in re.split(r"(?<=[.!?])\s+", str(brief.get("look", "")).strip()):
        head, colon, rest = sentence.partition(":")
        if colon and (NOT_LOOK.search(head) or re.search(r"\bbody\b", head, re.I)):
            sentence = rest.strip()
            sentence = sentence[:1].upper() + sentence[1:]
        sentence = MODEL_SUBJECT.sub("A %s," % what, sentence) if MODEL_SUBJECT.match(sentence) else sentence
        if INSTRUCTION.match(sentence):
            continue
        sentence = HELD.sub("", sentence).strip()
        if sentence and sentence[-1] not in ".!?":
            sentence += "."
        if len(sentence) > 3 and not NOT_LOOK.search(sentence) and not POSE.search(sentence):
            kept.append(sentence)
    return " ".join(kept)


def what_of(record, brief):
    """What the creature is called: its name, or for one known only by its room line ("A partridge attempts to hide in
    the undergrowth.") the words before the line's verb ("partridge"). A brief's model_subject wins: a body drawn for
    many mobs is named for all of them ("ordinary townsman", not "man passes by")."""
    if brief.get("model_subject"):
        return str(brief["model_subject"])
    given = brief.get("input") or {}
    names = given.get("names") or []
    if names:
        return re.sub(r"^(a|an|the) ", "", str(names[0]).strip(), flags=re.I)
    line = str((given.get("room") or [record["id"].split(":", 1)[1].replace("-", " ")])[0])
    words = re.sub(r"^(a|an|the) ", "", line.strip(), flags=re.I).split()
    kept = []
    for word in words:
        if kept and (word in ("is", "are", "with") or word.endswith("ly") or (word.endswith("s") and not word.endswith("ss"))):
            break
        kept.append(word)
    return " ".join(kept).strip(",.") or line


def prompt_for(record, brief, database=None, view="", base=None):
    """{prompt, size, kind, rig} for a mob's 3D-ready picture (rig: the rig type to choose in Tripo); with `view` (VIEWS) from that side, and with `base`, {n, file}
    of its first view, as the very same creature."""
    kind = kind_of(str(brief.get("archetype", "")))
    frame = FRAMES[kind]
    archetype = str(brief.get("archetype", ""))
    parts = [frame["text"].format(what=what_of(record, brief), view=VIEWS[view] if view else frame["view"],
                                  legs=LEGS.get(archetype, "eight"))]
    if base:
        parts.append(SAME_AS.format(**base))
    parts.append(COMMON)
    look = look_of(brief, what_of(record, brief))
    if look:
        parts.append("The creature: " + look)
    colours = brief.get("colours") or []
    if colours:
        parts.append("Its colours: %s." % ", ".join(colours))
    if brief.get("height_m"):
        parts.append("About %s m tall%s." % (brief["height_m"], " at the shoulder" if kind in ("quadruped",) else ""))
    key = (record.get("subject") or {}).get("key", "")
    words = words_of(key, database) if key else ""
    if words:
        parts.append("As the game describes it: \"%s\"" % words[:700])
    parts.append("Whatever pose the words above give, the stance and view asked first win.")
    return {"prompt": " ".join(" ".join(parts).split()), "size": SIZE, "kind": kind, "rig": frame["rig"]}


def figure_box(path):
    """(mask, box, edge_spread, size): the pixels that differ from the background (the median of the border), their
    box (x0, y0, x1, y1) or None, the share of border pixels off the background colour, and the picture's size."""
    import numpy
    from PIL import Image
    pixels = numpy.asarray(Image.open(path).convert("RGB")).astype(int)
    height, width = pixels.shape[:2]
    border = numpy.concatenate([pixels[:6].reshape(-1, 3), pixels[-6:].reshape(-1, 3),
                                pixels[:, :6].reshape(-1, 3), pixels[:, -6:].reshape(-1, 3)])
    background = numpy.median(border, axis=0)
    edge_spread = float((numpy.abs(border - background).sum(1) > BACKGROUND_DIFF).mean())
    mask = numpy.abs(pixels - background).sum(2) > BACKGROUND_DIFF
    ys, xs = numpy.nonzero(mask)
    if len(xs) == 0:
        return mask, None, edge_spread, (width, height)
    x0, x1 = numpy.percentile(xs, [0.1, 99.9])
    y0, y1 = numpy.percentile(ys, [0.1, 99.9])
    return mask, (float(x0), float(y0), float(x1), float(y1)), edge_spread, (width, height)


def parts_apart(mask, least=0.02):
    """How many separate figures the mask holds, each at least `least` of the largest's size (small specks ignored)."""
    import numpy
    try:
        from scipy import ndimage
    except ImportError:
        return None
    labels, count = ndimage.label(mask)
    if count == 0:
        return 0
    sizes = numpy.bincount(labels.ravel())[1:]
    return int((sizes >= least * sizes.max()).sum())


def views_agree(paths):
    """Notes where the views of one creature disagree in the figure's height (the same scale was asked)."""
    heights = {}
    for path in paths:
        try:
            _, box, _, (_, height) = figure_box(path)
        except ImportError:
            return []
        if box is not None:
            heights[os.path.basename(path)] = (box[3] - box[1]) / height
    if len(heights) < 2:
        return []
    low, high = min(heights.values()), max(heights.values())
    if high - low > VIEW_SLACK * high:
        return ["the views differ in the figure's height (%s): redraw so they match" %
                ", ".join("%s %.0f%%" % (name, 100 * share) for name, share in sorted(heights.items()))]
    return []


def check(path, kind):
    """([refusals], [notes]) for a 3D-ready picture of the body kind `kind`."""
    try:
        mask, box, spread, (width, height) = figure_box(path)
    except ImportError:
        return [], ["numpy or Pillow is not installed: the figure is not measured"]
    name = os.path.basename(path)
    if box is None:
        return ["%s: no figure found against the background" % name], []
    refused, notes = [], []
    x0, y0, x1, y1 = box
    if spread > BACKGROUND_SPREAD:
        refused.append("%s: the background is not plain (%.0f%% of the border differs)" % (name, 100 * spread))
    margins = {"left": x0 / width, "right": (width - 1 - x1) / width, "top": y0 / height, "bottom": (height - 1 - y1) / height}
    cut = [side for side, share in margins.items() if share < MARGIN]
    if cut:
        refused.append("%s: the figure touches the %s edge (cut off)" % (name, " and ".join(cut)))
    fill = (x1 - x0) * (y1 - y0) / float(width * height)
    if fill < FILL_AREA or max((x1 - x0) / width, (y1 - y0) / height) < FILL_SIDE:
        notes.append("%s: the figure fills little of the picture (%.0f%% of it)" % (name, 100 * fill))
    if kind == "biped":
        span = (x1 - x0) / max(y1 - y0, 1.0)
        if span < SPAN_FLOOR:
            refused.append("%s: the arms are short (fingertip span %.2f of the height, at least %.2f)" % (name, span, SPAN_FLOOR))
    apart = parts_apart(mask)
    if apart is not None and apart > 1:
        notes.append("%s: %d figures stand apart (one subject asked)" % (name, apart))
    return refused, notes


## What the visual review asks of each picture, by body kind (bulk_images.py review): what no measure sees.
QUESTIONS = {
    "common": ["Is it the creature its description says (kind, colours, build, age)?",
               "Is the whole body there, nothing cut off or hidden, on a plain background?",
               "Are the proportions natural for its kind (head size, leg length, body length)?",
               "Is it muted and sober, not cartoonish or glossy?",
               "Is anything there that should not be (rider, weapon, scenery, a second creature, text)?"],
    "quadruped": ["Exactly four legs, each clearly apart, none hidden?", "Is the tail clear of the legs?"],
    "many_legs": ["The right number of legs for its kind, each clearly apart?"],
    "bird": ["Two legs and feet showing, wings folded?"],
    "flying_bird": ["Both wings spread full length, the same size?"],
    "serpent": ["The whole length showing, no coil hiding another?"],
    "biped": ["Arms full length, fingertip span about the height?", "Legs about half the height, not long or short?",
              "Both hands open and empty, five fingers each?"],
}


def questions(kind):
    return QUESTIONS["common"] + QUESTIONS.get(kind, [])


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if len(argv) >= 2 and argv[0] == "prompt":
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        from thingsdb import core
        record = core.load(argv[1])
        made = prompt_for(record, core.active_brief(record) or {})
        print("%s, %s\n\n%s" % (made["kind"], made["size"], made["prompt"]))
    elif len(argv) >= 3 and argv[0] == "check":
        refused, notes = check(argv[1], argv[2])
        for line in refused:
            print("refused: " + line)
        for line in notes:
            print("note: " + line)
        print("ok" if not refused else "redraw")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
