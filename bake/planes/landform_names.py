"""Landform names for the plane and barrier classifiers."""
import re

from bake.shared import lexicon


def noun(form, singular):
    """The singular and regular plural of a named landform, excluding the form's other synonyms."""
    forms = [word for word in lexicon.words(form) if word in (singular, singular + "s")]
    if not forms:
        raise ValueError("No %s in %s" % (singular, form))
    return "(?:" + "|".join(map(re.escape, forms)) + ")"
