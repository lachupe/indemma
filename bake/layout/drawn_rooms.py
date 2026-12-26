from bake.layout.baked_layout import plain

WORLD = ""
LAYOUT_FIELDS = ("frames", "places", "rects")


class Laid:
    def __init__(self, document):
        layout = document["layout"]
        frames = plain(layout["frames"])
        self.frames, self.chain = frames["frame_of"], frames["chain"]
        self.local = plain(layout["places"])["local"]
        rects = plain(layout["rects"])
        self.centres, self.sizes, self.realised = rects["centres"], rects["sizes"], rects["realised"]

    def frame_of(self, room):
        if room in self.realised:
            return self.realised[room]
        return self.frames.get(room, WORLD)

    def drawn(self, room, coord):
        cell = self.local.get(room, coord)
        centre = self.centres.get(room, cell[:2])
        size = self.sizes.get(room, (1.0, 1.0))
        return [centre[0] - size[0] / 2.0, centre[1] - size[1] / 2.0, size[0], size[1]], int(cell[2])

    def stands(self, frame):
        return list(self.chain.get(frame, ()))
