"""The colour a room's rock takes from what its own text says of it: blackened by smoke, wet, rust-red or pale.

A word counts only in a sentence that also names the rock (walls, ceiling, stone...), so "a fire burns" or "the air is damp" does not stain
a wall. The pilot's hand list (`tone`) wins. Tones are multiplied over the place's rock colour and blended between rooms."""
from __future__ import annotations

import re

import numpy as np

# Multipliers of the rock's colour, in linear light: the vertex colour the palette shader takes as its instance tint.
TONES = {"": (1.0, 1.0, 1.0), "soot": (0.62, 0.59, 0.58), "damp": (0.80, 0.87, 0.92), "rust": (1.14, 0.90, 0.76), "pale": (1.22, 1.19, 1.13)}
WORDS = (("soot", r"\b(soot\w*|blackened|charred|scorch\w*|smoke-stained)\b"),
         ("damp", r"\b(damp\w*|wet|slim\w*|dripping|moss\w*|glisten\w*)\b"),
         ("rust", r"\b(rust\w*|ochre|reddish)\b"),
         ("pale", r"\b(limestone|chalk\w*|pale|marble|quartz)\b"))
ROCK = re.compile(r"\b(walls?|ceiling|roof|rocks?|stones?|floor|cavern|cave|tunnel)\b")


def of_text(text):
    """The tone a room's text gives its rock, "" for none."""
    sentences = [s for s in re.split(r"[.!?]+", " ".join((text or "").lower().split())) if ROCK.search(s)]
    for tone, words in WORDS:
        if any(re.search(words, s) for s in sentences):
            return tone
    return ""


# B9 (the user, 2026-11-30: "use, implement" the CC0 picks Ice001 and Rock050): the stone a shell's rock is drawn in, by frame. "ice": its rooms'
# words make their walls ice (119319 Narrow Crevasse, "icy walls"; its neighbour, "a wide cleft in glacial ice"); "hewn": its rooms are cut by
# hand (rooms.py finish "rough" or "finished": a mine, a delved hall). "" is the land's own rock. The game draws each with its own grain
# (RockMass.STONE_MAPS, assets/mountain/README.md); an ice frame's rock also takes ICE_ROCK for its colour, the grain alone being light
# and dark about the vertex colour.
STONES = ("", "ice", "hewn")
ICE_ROCK = "9fb1b8"         # a muted blue-grey, the colour of old glacier ice in shadow (the pilot's `rock` for a frame wins)
ICE_HOLDERS = re.compile(r"\b(walls?|ceiling|roof|rocks?|stones?|cavern|cave|tunnel|cleft|crevasse|chasm|passage|glaciers?|sides|halls?)\b")
# Ice as a thing (never "ice-cold"), or icy / frozen right before what holds the room: "icy walls", "glacial ice", "walls ... a thin layer of ice";
# not "an icy pool", "an icy breeze", "a frozen teardrop", "resembling a frozen waterfall" (A Dank Grotto, Abandoned Cavern, Natural Cavern).
ICE_NOUN = re.compile(r"(?<![-\w])ice(?![-\w])|\bglaci(?:er|ers|al)\b")
ICE_BEFORE = re.compile(r"\b(?:icy|frozen|ice-covered|ice-coated|ice-bound)\s+(?:walls?|ceiling|roof|rocks?|stones?|sides|cleft|crevasse|cavern|cave|tunnel|halls?|passage)\b")
HEWN_FINISHES = ("rough", "finished")


def stone_of_text(text):
    """"ice" where a sentence of a room's text names ice as a thing beside its walls or hollow (ICE_NOUN, ICE_HOLDERS) or calls them icy or
    frozen (ICE_BEFORE), else ""."""
    sentences = re.split(r"[.!?]+", " ".join((text or "").lower().split()))
    return "ice" if any(ICE_BEFORE.search(s) or ICE_NOUN.search(s) and ICE_HOLDERS.search(s) for s in sentences) else ""


def stone_of(rooms):
    """A frame's stone from its shell rooms (each with `.stone`, its words', and `.owner`, its finish): "ice" where half or more are ice, else
    "hewn" where half or more were cut by hand (HEWN_FINISHES), else "" (the land's rock). One rule for the whole hollow: its mesh takes one
    material."""
    rooms = [r for r in rooms if r.shell]
    if not rooms:
        return ""
    if 2 * sum(r.stone == "ice" for r in rooms) >= len(rooms):
        return "ice"
    return "hewn" if 2 * sum(r.owner in HEWN_FINISHES for r in rooms) >= len(rooms) else ""


def at(f, px, py):
    """(n, 3) multipliers at plan points: each room's tone, blended the way its heights are."""
    total, out = np.zeros(px.shape), np.zeros(px.shape + (3,))
    for r in f.members:
        (cx, cy), (hx, hy) = r.centre, r.half
        away = np.hypot(np.maximum(np.abs(px - cx) - hx * 0.6, 0), np.maximum(np.abs(py - cy) - hy * 0.6, 0))
        w = 1.0 / (away * away + 1.0) ** 2
        total += w
        out += w[..., None] * np.asarray(TONES[r.tone], float)
    return out / total[..., None]
