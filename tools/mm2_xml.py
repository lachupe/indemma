#!/usr/bin/env python3
"""MMapper's own .mm2 save (schema 42) as its mmapper2xml export, without MMapper.

The rooms come out byte for byte as MMapper's XmlMapStorage writes them (no `fingerprint` attribute, as the store's
exports: the catalogue works fingerprints out itself); the markers in the save's order, which can differ from an
export's. Proved 2026-11-25: the store's maps/nazgum-2026-09-30-0768b31a.mm2 gives maps/adra-2026-09-20-9c10a6c6.xml
with every room line identical and the same 664 markers. Read MMapper's src/mapstorage/mapstorage.cpp (loadRoom) and
XmlMapStorage.cpp (saveRoom) before changing either side.

    python3 tools/mm2_xml.py MAP.mm2 OUT.xml
"""
from __future__ import annotations

import struct
import sys
import zlib

MAGIC, SCHEMA = -5067007, 42  # 0xFFB2AF01; v25_05_0_area
DIRS = ['north', 'south', 'east', 'west', 'up', 'down', 'unknown']
TERRAIN = ('UNDEFINED INDOORS CITY FIELD FOREST HILLS MOUNTAINS SHALLOW WATER RAPIDS UNDERWATER ROAD BRUSH TUNNEL '
           'CAVERN').split()
ALIGN, LIGHT = 'UNDEFINED GOOD NEUTRAL EVIL'.split(), 'UNDEFINED DARK LIT'.split()
PORTABLE, RIDABLE = 'UNDEFINED PORTABLE NOT_PORTABLE'.split(), 'UNDEFINED RIDABLE NOT_RIDABLE'.split()
SUNDEATH = 'UNDEFINED SUNDEATH NO_SUNDEATH'.split()
EXIT_FLAGS = 'EXIT DOOR ROAD CLIMB RANDOM SPECIAL NO_MATCH FLOW NO_FLEE DAMAGE FALL GUARDED UNMAPPED'.split()
DOOR_FLAGS = 'HIDDEN NEED_KEY NO_BLOCK NO_BREAK NO_PICK DELAYED CALLABLE KNOCKABLE MAGIC ACTION NO_BASH'.split()
MOB_FLAGS = ('RENT SHOP WEAPON_SHOP ARMOUR_SHOP FOOD_SHOP PET_SHOP GUILD SCOUT_GUILD MAGE_GUILD CLERIC_GUILD '
             'WARRIOR_GUILD RANGER_GUILD AGGRESSIVE_MOB QUEST_MOB PASSIVE_MOB ELITE_MOB SUPER_MOB MILKABLE RATTLESNAKE').split()
LOAD_FLAGS = ('TREASURE ARMOUR WEAPON WATER FOOD HERB KEY MULE HORSE PACK_HORSE TRAINED_HORSE ROHIRRIM WARG BOAT '
              'ATTENTION TOWER CLOCK MAIL STABLE WHITE_WORD DARK_WORD EQUIPMENT COACH FERRY DEATHTRAP').split()
MARK_TYPES = ['TEXT', 'LINE', 'ARROW']
MARK_CLASSES = 'GENERIC HERB RIVER PLACE MOB COMMENT ROAD OBJECT ACTION LOCALITY'.split()
NONE = 0xFFFFFFFF


class Reader:
    """QDataStream's big-endian integers and UTF-16 QStrings (length in bytes, 0xFFFFFFFF for a null string)."""

    def __init__(self, data):
        self.data, self.at = data, 0

    def _take(self, fmt):
        value, = struct.unpack_from(fmt, self.data, self.at)
        self.at += struct.calcsize(fmt)
        return value

    def u8(self): return self._take('>B')
    def u16(self): return self._take('>H')
    def u32(self): return self._take('>I')
    def i32(self): return self._take('>i')

    def string(self):
        size = self.u32()
        if size == NONE:
            return ''
        text = self.data[self.at:self.at + size].decode('utf-16-be')
        self.at += size
        return text

    def coord(self):
        return self.i32(), self.i32(), self.i32()


def flags(bits, names):
    return [name for i, name in enumerate(names) if bits >> i & 1]


def read_mm2(raw):
    """The save as {'rooms': [room], 'marks': [mark], 'position': (x, y, z)}; rooms in the save's order."""
    magic, schema = struct.unpack_from('>iI', raw, 0)
    if magic != MAGIC:
        raise ValueError('not an MMapper .mm2 save')
    if schema != SCHEMA:
        raise ValueError(f'mm2 schema {schema}: only {SCHEMA} is read (MMapper mapstorage.cpp names the others)')
    r = Reader(zlib.decompress(raw[12:]))  # qCompress: a 4-byte size, then zlib
    room_count, mark_count = r.u32(), r.u32()
    position = r.coord()
    rooms = []
    for _ in range(room_count):
        room = dict(area=r.string(), name=r.string(), desc=r.string(), contents=r.string(), id=r.u32(),
                    server=r.u32(), note=r.string(), terrain=TERRAIN[r.u8()], light=LIGHT[r.u8()],
                    align=ALIGN[r.u8()], portable=PORTABLE[r.u8()], ridable=RIDABLE[r.u8()],
                    sundeath=SUNDEATH[r.u8()], mob=flags(r.u32(), MOB_FLAGS), load=flags(r.u32(), LOAD_FLAGS),
                    coord=r.coord(), exits=[])
        for d in DIRS:
            exit_bits, door_bits, door_name, to = r.u16(), r.u16(), r.string(), []
            while (target := r.u32()) != NONE:
                to.append(target)
            room['exits'].append((d, exit_bits, door_bits, door_name, sorted(to)))
        rooms.append(room)
    marks = []
    for _ in range(mark_count):
        marks.append(dict(text=r.string(), type=MARK_TYPES[r.u8()], cls=MARK_CLASSES[r.u8()], angle=r.i32(),
                          pos1=r.coord(), pos2=r.coord()))
    if r.at != len(r.data):
        raise ValueError(f'mm2: {len(r.data) - r.at} bytes left after the markers')
    return dict(rooms=rooms, marks=marks, position=position)


def text(value):
    """QXmlStreamWriter's escaping of text (it escapes the double quote in text too)."""
    return value.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;').replace('"', '&quot;')


def attr(value):
    return text(value).replace('\n', '&#10;').replace('\r', '&#13;').replace('\t', '&#9;')


def xml_lines(save):
    """XmlMapStorage::saveData()'s lines for `save`, rooms by id."""
    yield '<?xml version="1.0" encoding="UTF-8"?>'
    yield '<map type="mmapper2xml" version="1.0.0">'
    for room in sorted(save['rooms'], key=lambda one: one['id']):
        heads = [('id', str(room['id'])), ('server_id', str(room['server']) if room['server'] else ''),
                 ('name', room['name'])]
        yield '    <room' + ''.join(f' {k}="{attr(v)}"' for k, v in heads if v) + '>'
        yield from element('area', room['area'])
        for field in ('align', 'light', 'portable', 'ridable', 'sundeath', 'terrain'):
            yield from element(field, '' if room[field] == 'UNDEFINED' else room[field])
        x, y, z = room['coord']
        yield f'        <coord x="{x}" y="{y}" z="{z}"/>'
        for flag in room['load']:
            yield from element('loadflag', flag)
        for flag in room['mob']:
            yield from element('mobflag', flag)
        for d, exit_bits, door_bits, door_name, to in room['exits']:
            if not (exit_bits or door_bits or door_name or to):
                continue
            yield f'        <exit dir="{d}"' + (f' doorname="{attr(door_name)}"' if door_name else '') + '>'
            for target in to:
                yield from element('to', str(target), 12)
            for flag in flags(door_bits, DOOR_FLAGS):
                yield from element('doorflag', flag, 12)
            for flag in flags(exit_bits ^ 1, EXIT_FLAGS):  # EXIT is saved inverted, as NO_EXIT
                yield from element('exitflag', 'NO_EXIT' if flag == 'EXIT' else flag, 12)
            yield '        </exit>'
        yield from element('description', room['desc'])
        yield from element('contents', room['contents'])
        yield from element('note', room['note'])
        yield '    </room>'
    for mark in save['marks']:
        angle = f' angle="{mark["angle"]}"' if mark['angle'] else ''
        yield f'    <marker type="{mark["type"]}" class="{mark["cls"]}"{angle}>'
        yield '        <pos1 x="%d" y="%d" z="%d"/>' % mark['pos1']
        if mark['pos2'] != mark['pos1']:
            yield '        <pos2 x="%d" y="%d" z="%d"/>' % mark['pos2']
        if mark['type'] == 'TEXT':
            yield from element('text', mark['text'] or 'New Marker')
        yield '    </marker>'
    yield '    <position x="%d" y="%d" z="%d"/>' % save['position']
    yield '</map>'


def element(name, value, indent=8):
    if value:
        yield ' ' * indent + f'<{name}>{text(value)}</{name}>'


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if len(argv) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    with open(argv[0], 'rb') as handle:
        save = read_mm2(handle.read())
    with open(argv[1], 'w', encoding='utf-8', newline='\n') as out:
        for line in xml_lines(save):
            out.write(line + '\n')
    print(f'{argv[1]}: {len(save["rooms"])} rooms, {sum(1 for r in save["rooms"] if r["server"])} with a server id, '
          f'{len(save["marks"])} markers')
    return 0


if __name__ == '__main__':
    sys.exit(main())
