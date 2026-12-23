def listing(closed, named, twins=None):
    """T0's listing (FEAT.67 S4 K2): the reason each closed side has, {key: reason}. `named` is [(reason, keys)] in order of precedence (its
    pieces first, then the lists the file carries -- land, held -- then the reasons a side is left to another drawer); a side in none
    is "unlisted": nothing draws it and nothing says why. A side in none whose line another edge owns (`twins`: {key: twin}, side_compose's
    `same_as`) has its twin's reason. Nothing may drop silently: the check `side_rows` of release step 7sy reports the count of each reason."""
    def why(key):
        return next((w for w, keys in named if key in keys), "unlisted")
    out = {key: why(key) for key in closed}
    for key, twin in (twins or {}).items():
        if out.get(key) == "unlisted":
            out[key] = out.get(twin) or why(twin)
    return out
