#!/usr/bin/env python3
import sys

CLUSTERS = {
    "bree": {"tiles": [(13, 3), (13, 4), (13, 5)], "round": "117098", "views": [("close", "117098", 0.45, 18), ("middle", "117098", 0.7, 60), ("high", "117098", 1.2, 140),
                                                                                  ("crop-close", "117466", 0.45, 18)]},
    "shire": {"tiles": [(9, 5), (10, 5), (11, 5)], "round": "2852", "views": [("close", "2852", 0.45, 18), ("middle", "2852", 0.7, 60), ("high", "2852", 1.2, 140),
                                                                                ("forest-close", "2928", 0.45, 18), ("water-close", "3048", 0.45, 18)]},
    "swanfleet": {"tiles": [(14, 10), (15, 10), (16, 10)], "round": "11898", "views": [("close", "11898", 0.45, 18), ("middle", "11898", 0.7, 60), ("high", "11898", 1.2, 140),
                                                                                       ("pond-close", "11841", 0.45, 18)]},
    "misty": {"tiles": [(26, 3), (27, 3), (28, 3)], "round": "7864", "views": [("close", "7864", 0.45, 18), ("middle", "7864", 0.7, 60), ("high", "7864", 1.2, 140),
                                                                                 ("peak-close", "8216", 0.45, 18)]},
}
SECOND = {
    "hobbiton": {"tiles": [(10, 4), (11, 4)], "views": [("minis-middle", "1911", 0.7, 30), ("minis-high", "1911", 1.2, 70), ("low-far", "1911", 0.2, 90)]},
    "coast": {"tiles": [(3, 4), (3, 5)], "views": [("beach-close", "1367", 0.45, 24), ("shore-high", "110563", 1.0, 90)]},
    "blackhills": {"tiles": [(31, 9), (32, 9)], "views": [("close", "115261", 0.45, 24), ("middle", "115261", 0.7, 70), ("low-far", "115261", 0.2, 80)]},
    "square": {"tiles": [(5, 3)], "views": [("street-close", "114553", 0.6, 16)]},
    "snow": {"tiles": [(28, 2)], "views": [("close", "8560", 0.45, 24), ("high", "8560", 1.0, 80)]},
    "eastroad": {"tiles": [(16, 4), (17, 4)], "views": [("road-close", "5150", 0.45, 18), ("secret-unfound", "5156", 1.2, 16, "unfound"),
                                                        ("secret-found", "5156", 1.2, 16, "found")]},
}
SETS = {"first": CLUSTERS, "second": SECOND}
MAP_SIZE = 900
MAP_PITCH = 1.2
STATS_FRAMES = 30


def tiles_text(chosen="first"):
    return ";".join("%d,%d" % tile for cluster in SETS[chosen].values() for tile in cluster["tiles"])


def view_lines(chosen="first"):
    lines = ["#size 1280x800", "#atlas off"]
    for name, cluster in SETS[chosen].items():
        for label, room, pitch, size, *discovery in cluster["views"]:
            lines += ["#discovery %s" % word for word in discovery]
            lines += ["#echo %s-%s" % (name, label), "#view %s-%s:%s:orbit:0:%s:%d" % (name, label, room, pitch, size), "#stats %d" % STATS_FRAMES]
        if "round" in cluster:
            lines += ["#atlas on", "#echo %s-map" % name, "#view %s-map:%s:orbit:0:%s:%d" % (name, cluster["round"], MAP_PITCH, MAP_SIZE), "#stats %d" % STATS_FRAMES, "#atlas off"]
    return lines


def main(argv):
    chosen = argv[1] if len(argv) > 1 else "first"
    if argv[:1] == ["tiles"] and chosen in SETS:
        print(tiles_text(chosen))
    elif argv[:1] == ["views"] and chosen in SETS:
        print("\n".join(view_lines(chosen)))
    else:
        raise SystemExit("land_first_tiles.py tiles | views [%s]" % " | ".join(SETS))


if __name__ == "__main__":
    main(sys.argv[1:])
