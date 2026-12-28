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
MAP_SIZE = 900
MAP_PITCH = 1.2
STATS_FRAMES = 30


def tiles_text():
    return ";".join("%d,%d" % tile for cluster in CLUSTERS.values() for tile in cluster["tiles"])


def view_lines():
    lines = ["#size 1280x800", "#atlas off"]
    for name, cluster in CLUSTERS.items():
        for label, room, pitch, size in cluster["views"]:
            lines += ["#echo %s-%s" % (name, label), "#view %s-%s:%s:orbit:0:%s:%d" % (name, label, room, pitch, size), "#stats %d" % STATS_FRAMES]
        lines += ["#atlas on", "#echo %s-map" % name, "#view %s-map:%s:orbit:0:%s:%d" % (name, cluster["round"], MAP_PITCH, MAP_SIZE), "#stats %d" % STATS_FRAMES, "#atlas off"]
    return lines


def main(argv):
    if argv[:1] == ["tiles"]:
        print(tiles_text())
    elif argv[:1] == ["views"]:
        print("\n".join(view_lines()))
    else:
        raise SystemExit("land_first_tiles.py tiles | views")


if __name__ == "__main__":
    main(sys.argv[1:])
