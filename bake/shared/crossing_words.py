import re

DECK_NAME = re.compile(r"\b(?:(?:draw|foot)?bridge|causeway)\b(?! (?:overlook|inn)\b)", re.I)
NOT_ON_IT = re.compile(r"\b(?:below|under|underneath|beneath|shadow|near|before|by|path|trail|inn|cave|branch|(?:north|south|east|west) of)\b", re.I)
UNDER_IT = re.compile(r"\b(?:below|under|underneath|beneath|shadow)\b.*\b(?:draw|foot)?bridge\b", re.I)
WATER = re.compile(r"\b(?:streams?|rivers?|brooks?|creeks?|waters?|rapids|currents?|torrents?|rivulets?)\b", re.I)
OVER_IT = re.compile(r"\b(?:below|beneath|under|underneath|bridges|spans?|spanned|spanning|cross(?:es|ing)?|across|over)\b", re.I)
DRY = re.compile(r"\b(?:rain\w*|dry|empty|no water)\b", re.I)
FAR_DOWN = re.compile(r"\b(?:far (?:down |below)|crevices?|ravines?|gorges?|chasms?|canyons?|abyss|fissures?)\b", re.I)
SENTENCE = re.compile(r"(?<=[.!?;])\s+")


def on_a_bridge(name):
    return bool(DECK_NAME.search(name or "")) and not NOT_ON_IT.search(name or "")


def under_a_bridge(name):
    return bool(UNDER_IT.search(name or ""))


def over_water_sentences(text):
    return [said for said in SENTENCE.split(" ".join((text or "").split())) if WATER.search(said) and OVER_IT.search(said) and not DRY.search(said)]


def crosses_water(text):
    return any(not FAR_DOWN.search(said) for said in over_water_sentences(text))
