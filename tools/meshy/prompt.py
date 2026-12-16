#!/usr/bin/env python3
"""Make the picture prompt and the model prompt for one MUME thing, in one family. Data only: nothing is sent.

    tools/meshy/prompt.py things.json                 # prints the prompts and the next commands (a dry run)
    echo '{"class": "prop", "name": "an elven street lamp", "zone": "Grey Havens"}' | tools/meshy/prompt.py -
    tools/meshy/prompt.py weapon.json --model latest  # the 3D model to name in the bodies (default meshy-t2)

The route is picture first, then model (docs/current/assets-and-models.md, "Meshy"): the main prompt is the PICTURE prompt, for a picture from
words (tools/images/img.py new) and, when the thing has a zone, an optional second picture from it with Freyja's
painting of the zone as the colour reference (img.py import, then img.py edit --with); the model is image-to-3D
from the picture (meshy.py image3d --image-id). A short MODEL prompt (at most 600 characters, Meshy's text-to-3D
cap; it does as a texture prompt too) comes beside it for when words alone must make the model.

The input is a JSON object, or a list of them:

    {"class": "prop", "name": "...", "examine": "..." or "description": "...", "kind": "...",
     "two_handed": false, "culture": "...", "age": "new|kept|worn|ruined", "zone": "lhun-valley" or "the Lhun Valley",
     "size_m": [w, h, d] or a length, "colour": "...", "notes": "...", "effects": [{"kind": "glow", ...}]}

class is prop, weapon, item (armour too), wall_module (kind panel, archway, door, corner: a kit is always the set),
building, character, creature or icon; an object without one is a weapon, as this tool's input used to be.

Every word of the family is in tools/meshy/family.json: per class the view, the house look (which tools/images/img.py
--style reads too, so it is the one source), the negative, the target polycount and the Blender finish; per culture
(dunedain ... wild) who made it, its materials, muted colours, motifs and what to avoid; the four ages; the keyword
table that guesses a culture from the name and the description; the light words. The culture comes from the
"culture" field, else a keyword, else the zone's first culture (tools/meshy/zones.json, MESHY_ZONES), else none;
the output says which (culture_source). Hobbit style is for the Shire only. Light is never modelled: glow, shine
and flame words leave both prompts and come back as "effects" for the client's shaders, and gold and silver are
dull. Prompts are budgeted by whole sentences, the least important examine sentences dropped first, never cut.

The zone paintings ship with MMapper (its build fetches github.com/MUME/images and installs them with its assets), so
they are read from there: MUME_AREA_IMAGES, else the first MMapper assets folder found. --send stays refused:
spending is meshy.py's and img.py's, after the cost is confirmed.
"""

import argparse
import json
import os
import re
import shlex
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
FAMILY = os.path.join(HERE, "family.json")
ZONES = os.environ.get("MESHY_ZONES", os.path.join(HERE, "zones.json"))
# The store pack zones (FEAT.439, assets/zones), else MMapper's sideloaded assets (build) or installed assets
# (share/mmapper/assets); each holds areas/<zone>.jpg.
_MMAPPER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "MMapper")
_ZONES_PACK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "zones")
AREA_IMAGE_ROOTS = [_ZONES_PACK] + [os.path.join(_MMAPPER, d) for d in ("build-release/assets", "build/assets", "build-release/images",
                                                        "build/images")] + ["/usr/share/mmapper/assets",
                                                                            "/usr/local/share/mmapper/assets"]
AREA_IMAGES = os.environ.get("MUME_AREA_IMAGES") or next(
    (os.path.normpath(d) + "/" for d in AREA_IMAGE_ROOTS if os.path.isdir(os.path.join(d, "areas"))), AREA_IMAGE_ROOTS[0])
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from bake.shared import paths as store_paths  # noqa: E402

MESHY_STORE = store_paths.store("meshy")
IMAGE_TO_3D = "https://api.meshy.ai/openapi/v2/image-to-3d"
TEXT_TO_3D = "https://api.meshy.ai/openapi/v2/text-to-3d"

CONDITION = re.compile(r"\s*\((?:[^)]*)\)\s*$")
SENTENCE = re.compile(r"(?<=[.!?])\s+")
BE = {"is", "are", "was", "were", "be", "been", "being", "seems", "seem", "looks", "becomes", "become"}
JOINERS = {"with", "in", "on", "by", "when", "whenever", "if", "from", "of", "at", "to", "as", "softly", "faintly",
           "brightly", "dimly", "the", "a", "an", "and", "or", "but"}
ESSENTIAL = ("culture", "age", "size", "colour", "gems", "unlit", "ruined note")
ADJECTIVE_FORMS = {"lit", "aglow", "alight", "ablaze", "shiny", "radiant", "luminous", "luminescent",
                   "phosphorescent", "incandescent", "lustrous"}
LOOK_WORDS = re.compile(r"\b(made|wood|wooden|iron|steel|stone|carved|blade|handle|hilt|haft|leather|cloth|shaped|"
                        r"decorated|bound|plates?|rivet|engraved|painted|bronze|bone|oak|wool|fur|hide|shaft|head|"
                        r"guard|pommel|grip|edge|rim|boss|straps?|long|short|heavy|broad|wide|thick|tall|round|square)\b",
                        re.I)


def fold(text):
    """ASCII, as MMapper's toAsciiInPlace leaves an area name (Lhûn: Lhun)."""
    text = str(text).replace("æ", "ae").replace("Æ", "Ae").replace("ß", "ss").replace("ø", "o").replace("Ø", "O")
    return "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.combining(c))


def zone_slug(name):
    """An area's name as MMapper files its painting: lowercase, no leading "the ", spaces to dashes, ASCII."""
    if not name:
        return None
    text = re.sub(r"^the\s+", "", " ".join(str(name).split()).lower())
    return fold(text).replace(" ", "-")


def slug(text, length=40):
    words = re.sub(r"[^a-z0-9]+", " ", fold(text).lower()).split()
    out = ""
    for word in words:
        if len(out) + len(word) + 1 > length and out:
            break
        out = (out + "-" + word) if out else word
    return out or "thing"


def clean_name(name):
    """The name as the prompt wants it: no article, no condition suffix."""
    name = CONDITION.sub("", " ".join(str(name).split()))
    name = re.sub(r"^(a|an|the|some)\s+", "", name, flags=re.I)
    return name.strip()


def sentence(text):
    text = " ".join(str(text).split()).strip()
    if text and text[-1] not in ".!?":
        text += "."
    return text


def sentences(text):
    text = " ".join(str(text or "").split())
    return [sentence(s) for s in SENTENCE.split(text) if s.strip()] if text else []


def word_re(words):
    words = sorted(words, key=len, reverse=True)
    return re.compile(r"(?<![\w-])(" + "|".join(re.escape(w) for w in words) + r")(?![\w-])", re.I)


class Family:
    def __init__(self, path=FAMILY, zones_path=None):
        self.data = store_paths.read_json(path)
        self.classes = self.data["classes"]
        self.cultures = self.data["cultures"]
        self.ages = self.data["ages"]
        zones_path = zones_path or ZONES
        self.zones_path = zones_path
        self.zones = store_paths.read_json(zones_path) if os.path.exists(zones_path) else None
        effects = self.data["effects"]
        self.light = {kind: word_re(words) for kind, words in effects["kinds"].items()}
        self.light_kind = {w.lower(): kind for kind, words in effects["kinds"].items() for w in words}
        self.light_any = word_re(list(self.light_kind))
        self.light_phrase = re.compile(effects["light_phrase"], re.I)
        self.not_light = effects.get("not_light", {})
        self.not_light_after = effects.get("not_light_after", {})
        self.materials = effects["materials"]
        shine_words = effects["kinds"]["shine"] + effects["kinds"]["glow"]
        self.shine_material = re.compile(r"(?<![\w-])(" + "|".join(map(re.escape, shine_words)) + r")\s+(?:and\s+(\w+)\s+)?("
                                         + "|".join(map(re.escape, sorted(self.materials, key=len, reverse=True)))
                                         + r")(?![\w-])", re.I)
        self.dull = effects["dull_metals"]
        self.dull_re = re.compile(r"(?<![\w-])(?<!dull )(?<!pale grey )(" + "|".join(map(re.escape, self.dull))
                                  + r")(?![\w-])", re.I)
        colours = effects["colours"]
        self.colours = colours
        self.colour_re = word_re(list(colours))
        self.gems = word_re(self.data["gems"]["words"])
        # A keyword may stand in a hyphenated word (cave-troll); nature only counts when no people's word does.
        keywords = [(re.compile(r"(?<![A-Za-z0-9])" + re.escape(w) + r"(?![A-Za-z0-9])", re.I), c)
                    for w, c in self.data["culture_keywords"]["words"]]
        self.keywords = [k for k in keywords if k[1] != "wild"]
        self.nature_keywords = [k for k in keywords if k[1] == "wild"]
        self.age_words = {age: word_re(block["words"]) for age, block in self.ages.items()
                          if isinstance(block, dict) and "words" in block}

    def culture(self, cid):
        """A culture block with its 'inherit' filled in."""
        block = dict(self.cultures[cid])
        parent = block.get("inherit")
        if parent:
            merged = dict(self.cultures[parent])
            merged.update(block)
            block = merged
        return block

    def zone(self, slug_):
        if not slug_ or not self.zones:
            return None
        entry = self.zones.get(slug_)
        return entry if isinstance(entry, dict) and slug_ != "_about" else None

    def zone_key(self, slug_):
        """The zones.json key for a slug, also when a painting's file name drops a word of the area's name
        (the Road to the Grey Havens: road-to-grey-havens)."""
        if not slug_ or not self.zones or slug_ in self.zones:
            return slug_
        for key, entry in self.zones.items():
            if isinstance(entry, dict) and zone_slug(entry.get("name")) == slug_:
                return key
        return slug_

    def zone_cultures(self, slug_):
        entry = self.zone(slug_)
        if entry and entry.get("cultures"):
            return list(entry["cultures"]), "zones.json"
        fallback = self.data["zone_defaults"].get(slug_) if slug_ else None
        return ([fallback], "family.json zone_defaults") if fallback else ([], None)


class Light:
    """Takes light out of words: returns the words without it and the effects it stood for."""

    def __init__(self, family):
        self.f = family
        self.effects = []

    def effect(self, kind, source_text, original):
        data = self.f.data["effects"]
        colour = None
        found = self.f.colour_re.search(original)
        if found:
            colour = self.f.colours[found.group(1).lower()]
        elif kind == "flame":
            colour = data["flame_colour"]
        when = None
        match = re.search(r"\b(?:when|whenever|if)\s+([^.,;!?]+)", original, re.I)
        if match:
            when = " ".join(w for w in match.group(1).split() if w.lower() not in BE | {"the", "any"}).strip() or None
        add_effect(self.effects, {"kind": "glow" if kind == "glow" else kind, "colour": colour, "when": when,
                                  "from": source_text.strip()})

    def is_light(self, match, text):
        word = match.group(1).lower()
        after = text[match.end():].split()
        follows = re.sub(r"\W", "", after[0]).lower() if after else ""
        before = " ".join(text[:match.start()].lower().split())
        return (follows not in self.f.not_light.get(word, [])
                and not any(before.endswith(w) for w in self.f.not_light_after.get(word, [])))

    def words(self, text, as_name=False):
        """One sentence (or a name) without light. None when the sentence was about light and is dropped."""
        original = text
        for fused, pair in self.f.data["effects"]["name_words"].items():
            if fused.startswith("_"):
                continue
            plain, kind = pair
            pattern = re.compile(r"(?<![\w-])" + re.escape(fused) + r"(?![\w-])", re.I)
            if pattern.search(text):
                text = pattern.sub(plain, text)
                self.effect(kind, fused, original)
        phrase = self.f.light_phrase.search(text)
        if phrase and not as_name:
            self.effect("glow", phrase.group(0), original)
            return None

        def material(match):
            kind = self.f.light_kind[match.group(1).lower()]
            self.effect(kind, match.group(0), original)
            return (match.group(2) + " " if match.group(2) else "") + self.f.materials[match.group(3).lower()]
        text = self.f.shine_material.sub(material, text)
        text = self.f.dull_re.sub(lambda m: self.f.dull[m.group(1).lower()], text)
        while True:
            match = next((m for m in self.f.light_any.finditer(text) if self.is_light(m, text)), None)
            if not match:
                break
            word = match.group(1).lower()
            kind = self.f.light_kind[word]
            before = text[:match.start()].split()
            after = text[match.end():].split()
            previous = re.sub(r"\W", "", before[-1]).lower() if before else ""
            following = re.sub(r"\W", "", after[0]).lower() if after else ""
            adjective = word.endswith("ing") or word in ADJECTIVE_FORMS
            beside_noun = (following and not following.endswith("ly") and following not in JOINERS
                           and previous not in BE and text[match.end():match.end() + 1] == " ")
            self.effect(kind, word, original)
            if as_name or (adjective and beside_noun):
                text = articles(text[:match.start()] + text[match.end():])
                continue
            if adjective and following == "and" and len(after) > 1 and not after[1].lower().endswith("ly"):
                text = articles(text[:match.start()] + re.sub(r"^\s*and\b", "", text[match.end():]))
                continue
            # Light said as a verb: leave out its clause when it is a trailing one, else the whole sentence.
            start = max(text.rfind(",", 0, match.start()), text.rfind(";", 0, match.start()))
            if start <= 0:
                return None
            end = re.search(r"[,;.!?]", text[match.end():])
            end = match.end() + end.start() if end else len(text)
            tail = text[end:] if text[end:end + 1] in ",;" else text[end:].lstrip(",;")
            text = articles(text[:start] + (tail if tail.strip() else "."))
        return " ".join(text.split())


def articles(text):
    """Spaces and a/an set right after a word was taken out."""
    text = re.sub(r"\s+([,;.!?])", r"\1", re.sub(r"\s{2,}", " ", text)).strip()

    def article(match):
        word = "an" if match.group(2).lower() in "aeiou" else "a"
        return (word if match.group(1).islower() else word.capitalize()) + " " + match.group(2)
    return re.sub(r"(?<![\w-])(a|an|A|An)\s+(\w)", article, text)


def add_effect(effects, new):
    """Effects merge by kind: the first says it, later ones fill in what it lacks."""
    for old in effects:
        if old["kind"] == new["kind"]:
            for key in ("colour", "when"):
                if not old.get(key) and new.get(key):
                    old[key] = new[key]
            return
    effects.append({k: new.get(k) for k in ("kind", "colour", "when", "from") if k in new or k != "from"})


class Budget:
    """Parts of a prompt with a priority; the prompt is every part that fits, in order, whole sentences only."""

    def __init__(self, limit):
        self.limit = limit
        self.parts = []

    def add(self, priority, text, key=None):
        if text:
            self.parts.append((priority, len(self.parts), sentence(text), key))

    def build(self):
        chosen, size, left_out = set(), -1, []
        for priority, order, text, key in sorted(self.parts):
            # Once an examine sentence is left out, the less important ones are too, short or not.
            if size + 1 + len(text) <= self.limit and not (key == "examine" and "examine" in left_out):
                chosen.add(order)
                size += 1 + len(text)
            else:
                left_out.append(key or text)
        prompt = " ".join(text for _, order, text, _ in sorted(self.parts, key=lambda p: p[1]) if order in chosen)
        return prompt, left_out


def fmt(number):
    return ("%.2f" % float(number)).rstrip("0").rstrip(".")


def size_sentence(size, word):
    if size is None:
        return ""
    if isinstance(size, (int, float)):
        return "About %s m %s." % (fmt(size), word)
    size = list(size)
    if len(size) == 3:
        return "About %s m wide, %s m high and %s m deep." % tuple(fmt(s) for s in size)
    if len(size) == 2:
        return "About %s m wide and %s m high." % tuple(fmt(s) for s in size)
    return "About %s m %s." % (fmt(size[0]), word)


def first_match(patterns, texts):
    """The first (pattern's value, word, where) found: in the name before the description, earliest first."""
    for where, text in texts:
        best = None
        for pattern, value in patterns:
            match = pattern.search(text)
            if match and (best is None or match.start() < best[0] or
                          (match.start() == best[0] and len(match.group(0)) > len(best[2]))):
                best = (match.start(), value, match.group(0))
        if best:
            return best[1], best[2], where
    return None


def resolve_culture(family, thing, cls_id, name, description, zone, warnings):
    """(culture or None, source, reason)."""
    cls = family.classes[cls_id]
    explicit = thing.get("culture")
    if explicit:
        cid = str(explicit).strip().lower()
        if cid in ("none", "neutral", "generic"):
            return None, "explicit", "the entry says none"
        if cid in family.cultures:
            return cid, "explicit", "the entry's culture field"
        warnings.append("unknown culture %r (family.json cultures: %s); guessing instead"
                        % (explicit, ", ".join(family.cultures)))
    texts = [("name", fold(name).lower()), ("description", fold(description).lower())]
    zone_list, zone_from = family.zone_cultures(zone)
    found = None
    for text in texts:
        found = first_match(family.keywords, [text]) or first_match(family.nature_keywords, [text])
        if found:
            break
    if found:
        cid, word, where = found
        if cid != "wild" or cls_id != "character":
            same = [c for c in zone_list if c in family.cultures and c != cid
                    and family.cultures[c].get("family") == family.cultures[cid].get("family")]
            if same:
                return same[0], "keyword", "%r in the %s; %s, the zone's own %s culture" % (
                    word, where, same[0], family.cultures[cid].get("family"))
            return cid, "keyword", "%r in the %s" % (word, where)
    if cls.get("default_culture"):
        return cls["default_culture"], "class", "a %s with no keyword is %s" % (cls_id, cls["default_culture"])
    usable = [c for c in zone_list if c in family.cultures and c != "wild"]
    if usable:
        return usable[0], "zone", "the zone %s's first culture (%s)" % (zone, zone_from)
    if zone_list:
        return None, "none", "the zone %s is wild and a made thing gets no culture" % zone
    return None, "none", "no culture field, no keyword, no zone culture"


def resolve_age(family, thing, culture, name, description, warnings):
    explicit = thing.get("age")
    if explicit:
        age = str(explicit).strip().lower()
        if age in family.age_words:
            return age, "explicit"
        warnings.append("unknown age %r (new, kept, worn, ruined); guessing instead" % explicit)
    block = family.culture(culture) if culture else {}
    if block.get("no_age"):
        return None, "none"
    found = first_match([(pattern, age) for age, pattern in family.age_words.items()],
                        [("name", fold(name)), ("description", fold(description))])
    if found:
        return found[0], "keyword %r in the %s" % (found[1], found[2])
    if block.get("default_age"):
        return block["default_age"], "culture"
    return family.ages["default"], "default"


def culture_picture(family, culture, gear=False):
    """The culture's block for a picture; weapons, items and clothes take its gear materials, not its building's."""
    if not culture:
        return family.data["no_culture"]["picture"]
    block = family.culture(culture)
    if gear and block.get("gear"):
        block["materials"] = block["gear"]
    if gear:  # a building's motifs (round doors, gables) mean nothing on a cloak or a blade
        block["motifs"] = block.get("gear_motifs", block["motifs"])
        block["avoid"] = block.get("gear_avoid", block["avoid"])
    template = family.data["wild_picture"] if culture == "wild" else family.data["culture_picture"]
    return template.format(**block)


def culture_model(family, culture, gear=False):
    if not culture:
        return family.data["no_culture"]["model"]
    block = family.culture(culture)
    return block.get("model_gear", block["model"]) if gear else block["model"]


def zone_palette(family, entry):
    drop = [w.lower() for w in family.data["shared"]["zone_palette_drop"]]
    kept = []
    for colour in entry.get("palette", []):
        words = fold(colour).lower()
        if any(re.search(r"(?<![\w-])" + re.escape(w) + r"(?![\w-])", words) for w in drop):
            continue
        kept.append(colour)
    return kept


def request(thing, family=None, model="meshy-t2"):
    """The prompts, bodies and next commands for one thing."""
    family = family or Family()
    warnings = []
    cls_id = str(thing.get("class") or "weapon").strip().lower()
    cls_id = family.data["class_aliases"].get(cls_id, cls_id)
    if cls_id not in family.classes:
        raise ValueError("unknown class %r (family.json classes: %s)" % (thing.get("class"), ", ".join(family.classes)))
    cls = family.classes[cls_id]
    if model not in family.data["models"]["choices"]:
        raise ValueError("unknown model %r (%s)" % (model, ", ".join(family.data["models"]["choices"])))
    raw_name = clean_name(thing.get("name", ""))
    if not raw_name:
        raise ValueError("a thing needs a name")
    raw_description = " ".join(str(thing.get(k) or "") for k in ("description", "examine")).strip()

    light = Light(family)
    for effect in thing.get("effects") or []:
        add_effect(light.effects, dict(effect, **{"from": effect.get("from", "the entry")}))
    for word in re.findall(r"[a-z]+", fold(raw_name).lower()):
        for effect in family.data["effects"]["named"].get(word, []):
            add_effect(light.effects, dict(effect, **{"from": "the name %s" % word}))
    name = light.words(raw_name, as_name=True) or raw_name
    kept, dropped_light = [], 0
    for line in sentences(raw_description):
        clean = light.words(line)
        if clean is None:
            dropped_light += 1
        elif clean.strip(" .!?"):
            kept.append(sentence(clean))
    colour = light.words(str(thing["colour"])) if thing.get("colour") else None
    notes = [s for s in (light.words(n) for n in sentences(thing.get("notes"))) if s]
    gems_asked = bool(family.gems.search(fold(raw_name + " " + raw_description)))

    zone = family.zone_key(zone_slug(thing.get("zone")))
    zone_entry = family.zone(zone)
    if zone and family.zones is None:
        warnings.append("no zones.json at %s: no zone line, the zone's culture from family.json only" % family.zones_path)
    elif zone and zone_entry is None:
        warnings.append("zone %r is not in zones.json" % zone)
    reference = None
    if zone:
        painting = os.path.join(AREA_IMAGES, (zone_entry or {}).get("painting") or "areas/%s.jpg" % zone)
        if os.path.exists(painting):
            reference = os.path.abspath(painting)
        else:
            warnings.append("no painting for zone %s at %s" % (zone, painting))

    culture, culture_source, culture_reason = resolve_culture(family, thing, cls_id, raw_name, raw_description,
                                                              zone, warnings)
    if culture == "hobbit" and zone != "shire":
        if zone:
            warnings.append("hobbit style is for the Shire only and the zone is %s: hobbit style dropped" % zone)
            rest = dict(thing, culture=None)
            texts = (re.sub(r"(?i)hobbit\w*|halfling|smial", "", raw_name),
                     re.sub(r"(?i)hobbit\w*|halfling|smial", "", raw_description))
            culture, culture_source, reason = resolve_culture(family, rest, cls_id, texts[0], texts[1], zone, [])
            if culture == "hobbit":
                culture, culture_source, reason = None, "none", "nothing else applies"
            culture_reason = "hobbit dropped outside the Shire; then " + reason
        else:
            warnings.append("hobbit style is for the Shire only and no zone was given: give zone 'shire' or a culture")
    age, age_source = resolve_age(family, thing, culture, raw_name, raw_description, warnings)

    kind = thing.get("kind")
    kinds = cls.get("kinds", {})
    if cls_id == "weapon" and kind not in kinds:
        found = first_match([(re.compile(r"(?<![\w-])" + re.escape(w) + r"(?![\w-])", re.I), k)
                             for w, k in cls["kind_words"]],
                            [("name", fold(raw_name)), ("description", fold(raw_description))])
        if kind:
            warnings.append("unknown weapon kind %r" % kind)
        kind = found[0] if found else None
    if cls_id == "wall_module" and kind not in kinds:
        if kind:
            warnings.append("unknown wall kit piece %r (panel, archway, door, corner)" % kind)
        kind = "panel"
    kind_block = kinds.get(kind, {}) if kind else {}
    # A kit's measured sizes (docs/current/assets-and-models.md, "Model sizes") win over the class's generic ones.
    kit_size = family.culture(culture).get("kit_sizes", {}).get(kind, {}) if culture and cls_id == "wall_module" else {}
    size = thing.get("size_m", kit_size.get("size_m", kind_block.get("size_m")))
    if kind_block.get("needs_size") and size is None:
        warnings.append("measure the fitted archway's clear opening and give the door leaf's size_m")

    # An item's own shape wins over its kind's stock one (MUME's flail is a threshing flail, not the kind's morning star).
    shape = thing.get("shape") or kind_block.get("shape")
    if shape and kit_size.get("note"):
        shape += ". " + kit_size["note"].rstrip(".")
    if shape and thing.get("two_handed"):
        shape += ", held in two hands"
    unlit = any(e["kind"] in ("glow", "flame") for e in light.effects)
    limits = family.data["limits"]
    shared = family.data["shared"]

    picture = Budget(limits["picture_prompt"])
    picture.add(0, kind_block.get("view") or cls["picture_view"])
    picture.add(0, shared["looks"][cls["look"]])
    picture.add(1, culture_picture(family, culture, cls.get("gear")), "culture")
    if age:
        picture.add(2, family.ages[age]["picture"], "age")
    picture.add(0, "%s: %s%s." % (cls["object_word"], name, (", " + shape) if shape else ""))
    picture.add(1, size_sentence(size, cls["size_word"]), "size")
    if colour:
        picture.add(1, "Colours: %s." % colour.rstrip("."), "colour")
    if gems_asked:
        picture.add(1, shared["gems"], "gems")
    for note in notes:
        picture.add(3, note, "notes")
    ranked = rank(kept)
    for order, line in ranked:
        picture.add(4 + order / 1000.0, line, "examine")
    if zone_entry and cls.get("zone_line"):
        # The zone's words lose their light too, but it is the painting's light, not an effect of the thing.
        palette = zone_palette(family, zone_entry)
        if palette:
            line = shared["zone_line"].format(name=zone_entry.get("name", zone), palette=", ".join(palette))
            picture.add(5, Light(family).words(line), "zone")
        if cls.get("zone_notes") and zone_entry.get("notes"):
            for note_line in sentences(zone_entry["notes"])[:1]:
                cleaned = Light(family).words(note_line)
                if cleaned:
                    picture.add(6, shared["zone_notes"].format(notes=cleaned), "zone notes")
    if age == "ruined" and cls.get("ruined_note"):
        picture.add(1, cls["ruined_note"], "ruined note")
    if unlit:
        picture.add(1, shared["unlit"], "unlit")
    picture.add(0, cls.get("picture_close_ruined") if age == "ruined" and cls.get("picture_close_ruined") else cls["picture_close"])
    picture_prompt, picture_left = picture.build()

    short_shape = kind_block.get("short") or shape
    model_text = Budget(limits["model_prompt"])
    model_text.add(0, cls["model_preamble"])
    model_text.add(1, culture_model(family, culture, cls.get("gear")), "culture")
    if age:
        model_text.add(2, family.ages[age]["model"], "age")
    model_text.add(0, "Object: %s%s." % (name, (", " + short_shape) if short_shape else ""))
    model_text.add(1, size_sentence(size, cls["size_word"]), "size")
    if colour:
        model_text.add(1, "Colours: %s." % colour.rstrip("."), "colour")
    if unlit:
        model_text.add(2, "Unlit, no flame.", "unlit")
    if gems_asked:
        model_text.add(2, "Gems matte and flat-coloured.", "gems")
    for note in notes:
        model_text.add(3, note, "notes")
    for order, line in ranked:
        model_text.add(4 + order / 1000.0, line, "examine")
    model_prompt, model_left = model_text.build()
    if len(model_prompt) > limits["model_prompt"]:
        raise ValueError("the model prompt's fixed parts are over %d characters" % limits["model_prompt"])
    dropped = model_left.count("examine")
    if dropped:
        warnings.append("model prompt: %d of %d examine sentences left out to stay within %d characters"
                        % (dropped, len(kept), limits["model_prompt"]))
    for which, left, limit in (("picture", picture_left, limits["picture_prompt"]),
                               ("model", model_left, limits["model_prompt"])):
        lost = [k for k in dict.fromkeys(left) if k in ESSENTIAL]
        if lost:
            warnings.append("%s prompt: left out the %s to stay within %d characters" % (which, ", ".join(lost), limit))
    if picture_left.count("examine"):
        warnings.append("picture prompt: %d examine sentences left out" % picture_left.count("examine"))
    if dropped_light:
        warnings.append("%d sentence(s) about light left out of both prompts (see effects)" % dropped_light)

    texture = Budget(limits["model_prompt"])
    texture.add(0, "%s: %s." % (cls["object_word"], name))
    texture.add(0, culture_model(family, culture, cls.get("gear")))
    if age:
        texture.add(1, family.ages[age]["model"])
    if colour:
        texture.add(1, "Colours: %s." % colour.rstrip("."))
    texture.add(0, "Muted, matte, flat hand-painted colours, sober Middle-earth style, no glow, no text.")
    texture_prompt, _ = texture.build()

    negative = [w for w in shared["negative"] + cls["negative"]
                if not (gems_asked and w in shared["gem_negative"])
                and not (w == "ivy" and age == "ruined" and cls.get("picture_close_ruined"))]
    negative = ", ".join(dict.fromkeys(negative))
    polycount = kind_block.get("polycount", cls["polycount"])
    model_info = family.data["models"]["choices"][model]
    # Meshy API v2 bodies (one call paints too; v2 has no negative prompt or symmetry field). A texture prompt needs the
    # meshy-7 paint model: meshy-n1 paints from a picture alone.
    text3d = {"prompt": model_prompt, "ai_model": model, "topology": "triangle", "target_polycount": polycount,
              "should_remesh": True, "should_texture": True, "texture_model": "meshy-7", "texture_prompt": texture_prompt,
              "enable_pbr": False, "target_formats": ["glb"], "moderation": False}
    image3d = {"ai_model": model, "topology": "triangle", "target_polycount": polycount, "should_remesh": True,
               "should_texture": True, "texture_model": "meshy-7", "enable_pbr": False, "target_formats": ["glb"],
               "texture_prompt": texture_prompt}
    if cls.get("pose_3d"):
        text3d["pose_mode"] = image3d["pose_mode"] = cls["pose_3d"]
    if model_info.get("smart_topology"):
        # T2 and T2.5 (Meshy's game models) make their own smart topology, no remesh, as meshy.py sends them.
        for body in (text3d, image3d):
            body.pop("should_remesh", None)
    text3d["_indemma"] = {"name": name, "class": cls_id, "kind": kind, "endpoint": TEXT_TO_3D}

    group = culture or ("beasts" if cls_id == "creature" else "things")
    picture_id = "%s/%s/%s" % (group, cls["id_group"], slug(name))
    out = {
        "name": name, "class": cls_id, "kind": kind,
        "culture": culture, "culture_source": culture_source, "culture_reason": culture_reason,
        "age": age, "age_source": age_source,
        "zone": zone, "zone_name": (zone_entry or {}).get("name"), "reference_image": reference,
        "effects": light.effects,
        "picture": {"id": picture_id, "prompt": picture_prompt, "negative": negative, "aspect":
                    kind_block.get("aspect", cls["aspect"]), "pose": cls.get("pose")},
        "model": {"ai_model": model, "prompt": model_prompt, "negative": negative, "texture_prompt": texture_prompt,
                  "target_polycount": polycount, "text3d_body": text3d, "image3d_body": image3d},
        "warnings": warnings,
    }
    out["then"] = then(family, out, cls, model_info, thing)
    return out


def rank(lines):
    """Examine sentences by importance: the first, then those that say how it looks, then the rest; 'You ...' last."""
    ranked = []
    for i, line in enumerate(lines):
        if re.match(r"(you|it seems|it is said)\b", line, re.I):
            level = 3
        elif i == 0:
            level = 0
        elif LOOK_WORDS.search(line):
            level = 1
        else:
            level = 2
        ranked.append((level * 100 + i, line))
    return ranked


def then(family, out, cls, model_info, thing):
    """The next commands, in order; credits in the comments. Nothing here runs by itself."""
    q = shlex.quote
    models = family.data["models"]
    pid = out["picture"]["id"]
    job = pid.replace("/", "-")
    job_dir = os.path.join(MESHY_STORE, job)
    words = [w for w in re.sub(r"[^A-Za-z0-9]+", " ", fold(out["name"])).split()]
    name = "_".join(w[:1].upper() + w[1:] for w in words) or "Thing"
    steps = []
    new = "tools/images/img.py new %s --prompt %s --aspect %s" % (pid, q(out["picture"]["prompt"]), out["picture"]["aspect"])
    if out["picture"].get("pose"):
        new += " --pose " + out["picture"]["pose"]
    # The free way first (the user, 2026-10-10: ChatGPT's desktop app makes pictures in bulk): a thing of the database
    # goes out in a batch with the others that wait (tools/images/bulk_images.py); one picture can be pasted by hand and
    # brought in with img.py import. Meshy's picture is the fallback.
    steps.append("# free: tools/images/bulk_images.py export %s, paste the batch's prompts.md into the ChatGPT desktop "
                 "app, save the pictures to its inbox/, bulk_images.py import NAME; or this prompt alone into ChatGPT, "
                 "then tools/images/img.py import FILE %s --provider chatgpt --prompt-file PROMPT.txt"
                 % ("--ids " + str(thing["thing"]) if thing.get("thing") else "--family FAMILY", pid))
    steps.append(new + "  # %d credits (%s), the fallback" % (models["picture_credits"], models["picture_model"]))
    use = pid
    if out["reference_image"]:
        painting = "zones/%s/painting" % out["zone"]
        steps.append("tools/images/img.py show %s >/dev/null || tools/images/img.py import %s %s --provider mmapper "
                     "--subject %s  # free, once per zone" % (painting, q(out["reference_image"]), painting,
                                                              q("Freyja's painting of %s, style reference"
                                                                % (out["zone_name"] or out["zone"]))))
        use = pid + "-zone"
        edit = family.data["shared"]["zone_edit"].format(name=out["zone_name"] or out["zone"])
        steps.append("tools/images/img.py edit %s --with %s --as %s --prompt %s  # %d credits, optional: the zone's "
                     "colours from the painting" % (pid, painting, use, q(edit), models["edit_credits"]))
    if use != pid:
        steps.append("# look at the picture before any 3D credit: tools/images/img.py path %s (use %s if the edit "
                     "was skipped)" % (use, pid))
    else:
        steps.append("# look at the picture before any 3D credit: tools/images/img.py path %s" % pid)
    if cls.get("picture_only"):
        steps.append(cls["finish"])
        return steps
    image3d = "tools/meshy/meshy.py image3d %s --image-id %s --model %s --polys %d" % (
        job, use, out["model"]["ai_model"], out["model"]["target_polycount"])
    if cls.get("pose_3d"):
        image3d += " --pose " + cls["pose_3d"]
    image3d += " --texture-prompt %s  # %d credits" % (q(out["model"]["texture_prompt"]), model_info["credits"])
    steps.append(image3d)
    model_file = os.path.join(job_dir, "model.glb")
    steps.append("tools/meshy/meshy.py outline %s" % model_file)
    if cls.get("pose_3d"):
        height = thing.get("size_m") if isinstance(thing.get("size_m"), (int, float)) else cls.get("height_m", 1.8)
        steps.append("tools/meshy/meshy.py rig %s --height %s  # 5 credits, bipeds only" % (job, fmt(height)))
    kit = family.culture(out["culture"]).get("kit", out["culture"].replace("-", "_")) if out["culture"] else "plain"
    steps.append(cls["finish"].format(model=model_file, job_dir=job_dir, Name=name, slug=slug(out["name"]),
                                      kind=out["kind"] or "sword", kit=kit))
    if cls.get("after_finish"):
        steps.append(cls["after_finish"])
    if cls.get("kit_note"):
        steps.append("# " + cls["kit_note"])
    steps.append("# words only (the weakest route): save model.text3d_body as body.json, then "
                 "tools/meshy/meshy.py text3d %s --body body.json  # %d credits, mesh and paint in one task"
                 % (job, model_info["credits"]))
    return steps


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("input", help="a JSON file with one thing or a list, or - for stdin")
    parser.add_argument("--model", default=None, choices=["latest", "meshy-7.1", "meshy-6", "meshy-6-lite", "meshy-t2", "meshy-t2.5"],
                        help="Meshy's 3D model named in the bodies and commands (default meshy-t2, the game model: "
                             "smart topology, 15 credits from a picture; latest is 7.1, 30, best for carving)")
    parser.add_argument("--dry-run", action="store_true", default=True,
                        help="print the prompts (the default and the only mode)")
    parser.add_argument("--send", action="store_true", help="refused: send with tools/images/img.py and tools/meshy/meshy.py")
    args = parser.parse_args(argv)
    if args.send:
        print("prompt.py: --send is gone: make the picture with tools/images/img.py new, the model with "
              "tools/meshy/meshy.py image3d (docs/current/assets-and-models.md, 'Meshy'); the output's 'then' lists the commands", file=sys.stderr)
        return 2
    family = Family()
    data = json.loads(sys.stdin.read()) if args.input == "-" else store_paths.read_json(args.input)
    things = data if isinstance(data, list) else [data]
    outputs = [request(thing, family, args.model or family.data["models"]["default"]) for thing in things]
    for out in outputs:
        for warning in out["warnings"]:
            print("prompt.py: %s: %s" % (out["name"], warning), file=sys.stderr)
    json.dump(outputs if isinstance(data, list) else outputs[0], sys.stdout, indent=2, ensure_ascii=False)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
