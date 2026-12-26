from __future__ import annotations

import asyncio
import contextlib
import json
import os
import re
import zlib

from bake.shared import map_seed
from tools.play_server import replay, wire
from tools.play_server.exact import FROM_MUME, TO_MUME

GREETING = (
    b"\xff\xfd\x1f\xff\xfd\x18\xff\xfd*\xff\xfbV\xff\xfbF\xff\xfd'\xff\xfb\xc9\r\n"
    b"                               ***  MUME IX  ***\r\n\r\n"
    b"                              In progress at FIRE\r\n"
    b"                      (Free Internet Roleplay Experiences)\r\n"
    b"                       Hosted at HEIG-VD (www.heig-vd.ch)\r\n\r\n"
    b"              Adapted from J.R.R. Tolkien's Middle-earth world and\r\n"
    b"                    maintained by CryHavoc, Manwe, and Nada.\r\n\r\n"
    b"              Original code DikuMUD I (help credits), created by:\r\n"
    b"        S. Hammer, T. Madsen, K. Nyboe, M. Seifert, and H.H. Staerfeldt.\r\n\r\n"
    b"If you have never played MUME before, type NEW to create a new character,\r\n"
    b"or ? for help.\r\n\r\n"
)
NAME_PROMPT = "By what name do you wish to be known? "
PASSWORD_PROMPT = "Account password: "
ACCOUNT, PASSWORD, CHARACTER, CHARACTER2 = "standin", "stand-in-only", "Tester", "Rover"
MENU = ("Available commands:\r\n"
        "  list [<sort>]                  - List the characters in this account\r\n"
        "  play <name>                    - Play character <name>\r\n"
        "  menu                           - Display this menu\r\n"
        "  quit                           - Leave the account menu; logs you out\r\n\r\n"
        "Where <sort> can be one of: side, race, level, alphabetic, and custom.\r\n\r\n")
DIRECTIONS = ("north", "east", "south", "west", "up", "down")
START_ROOM = 3926
PRACTICE = "\r\n".join(("You have <status>-1</status> practice sessions left.",
                        "<header>Skill             Knowledge  Difficulty  Class</header>", "\u2500" * 48,
                        "Bandage           Bad        Easy        None", "Climb             Bad        Very easy   None",
                        "Parry             Fair       Normal      Warrior"))
PRACTICE_ROVER = "\r\n".join(("You have <status>-1</status> practice sessions left.",
                              "<header>Skill             Knowledge  Difficulty  Class</header>", "\u2500" * 48,
                              "Bandage           Bad        Easy        None", "Climb             Bad        Very easy   None",
                              "Swim              Fair       Normal      Scout"))
TROPHY_ROWS = (
    (2, 3, "a grey wolf"),
    (1, 1, "an orc scout"),
    (3, 4, "a wild boar"),
    (1, 0, "#Ugluk"),
)
TROPHY_ROWS_ROVER = (
    (1, 2, "a brown bear"),
)
INN_OFFER = (
    "An old innkeeper tells you 'It will cost you 1 gold coin, 2 silver pennies, and 27 copper pennies per day.'\r\n"
    "You have enough money for at least five years!"
)
GOLD, SILVER = 2000, 100
START_COPPER = 20000
CHARACTERS = {
    CHARACTER.lower(): {
        "name": CHARACTER,
        "carried": ["a torch"],
        "worn": [("<worn on body>", "a shining chain mail shirt (flawless)")],
        "copper": START_COPPER,
        "trophies": TROPHY_ROWS,
        "practice": PRACTICE,
    },
    CHARACTER2.lower(): {
        "name": CHARACTER2,
        "carried": ["a water skin"],
        "worn": [("<worn about body>", "a forest green cloak (flawless)")],
        "copper": 12345,
        "trophies": TROPHY_ROWS_ROVER,
        "practice": PRACTICE_ROVER,
    },
}
DEFAULT_SELL_COPPER = 215
DEFAULT_PAGE_SIZE = 20
PAGER_LINE = "*** Return: continue, b: back, r: redisplay, q: quit (%d%%) ***"
SHOPKEEPER_WORDS = ("shopkeeper", "keeper", "armourer", "grocer", "merchant", "smith", "butcher", "weaponsmith", "trader", "vendor", "shop")
SHOP_STOCK = (
    {"number": 101, "count": "twelve", "plural": "fine leather helmets", "singular": "a fine leather helmet",
     "condition": "flawless", "age": "new", "price": "4 silver 41 copper", "copper": 441, "group": 0},
    {"number": 102, "count": "four", "plural": "great helms", "singular": "a great helm",
     "condition": "flawless", "age": "new", "price": "4 gold 17 silver", "copper": 9700, "group": 0},
    {"number": 103, "count": "six", "plural": "pot helms", "singular": "a pot helm",
     "condition": "flawless", "age": "new", "price": "1 gold 5 silver", "copper": 2500, "group": 0},
    {"number": 203, "count": "six", "plural": "iron broadswords", "singular": "an iron broadsword",
     "condition": "flawless", "age": "new", "price": "2 gold 15 silver", "copper": 5500, "group": 1},
    {"number": 304, "count": "nine", "plural": "strips of dried meat", "singular": "a strip of dried meat",
     "condition": "flawless", "age": "fresh", "price": "17 copper", "copper": 17, "group": 2},
)
GUILD_SKILLS = (
    {"name": "Bash", "used": 1, "most": 11, "pct": 25, "difficulty": "Hard", "advice": "Hard to improve"},
    {"name": "Parry", "used": 3, "most": 11, "pct": 45, "difficulty": "Normal", "advice": "Learning more could help you"},
    {"name": "Rescue", "used": 0, "most": 8, "pct": 0, "difficulty": "Easy", "advice": "Easy to improve"},
    {"name": "Slashing", "used": 2, "most": 11, "pct": 38, "difficulty": "Normal", "advice": "Learning more could help you"},
)
GUILD_SPELLS = (
    {"name": "Block door", "used": 2, "most": 11, "pct": 35, "difficulty": "Normal", "advice": "Hard to improve"},
    {"name": "Detect magic", "used": 1, "most": 8, "pct": 51, "difficulty": "Easy", "advice": "Easy to improve"},
    {"name": "Identify", "used": 0, "most": 16, "pct": 0, "difficulty": "Hard", "advice": "Takes some time to learn"},
)
NEWS_POSTS = (
    {"number": 21000, "flag": "-", "title": "Welcome to Arda", "author": "Varda",
     "body": "Welcome to the lands of Middle-earth. Mind the roads after dusk."},
    {"number": 21001, "flag": "+", "title": "Ranger patrols along the Greenway", "author": "Elrond",
     "body": "Rangers report quiet crossings north of Bree and clear weather along the Greenway."},
    {"number": 21002, "flag": "*", "title": "Bree market hours", "author": "Manwe",
     "body": "The shops of Bree-town are open from dawn until dusk for travellers and merchants."},
    {"number": 21003, "flag": "*", "title": "Winter roads in Eriador", "author": "Estel",
     "body": "Frost has settled over the Downs. Carry a torch and warm provisions on the road."},
)
VOID = "You have been idle, and are pulled into a void."
SELF = 1
SPLIT_S = 0.05


def escape(words):
    return words.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def parse_numbered(query):
    text = query.strip().lower()
    if not text:
        return 1, ""
    head, dot, tail = text.partition(".")
    if dot and head.isdigit():
        return int(head), tail
    return 1, text


def item_matches(thing, needle):
    if not needle:
        return False
    low = thing.lower()
    if " " in needle:
        return needle in low
    words = re.findall(r"[a-z0-9]+", low)
    return any(part.startswith(needle) for part in words)


def pick_item(items, query):
    number, needle = parse_numbered(query)
    if number <= 0 or not needle:
        return -1, None
    seen = 0
    for index, thing in enumerate(items):
        if item_matches(thing, needle):
            seen += 1
            if seen == number:
                return index, thing
    return -1, None


def format_money(copper):
    gold, rem = divmod(max(0, copper), GOLD)
    silver, pennies = divmod(rem, SILVER)
    parts = []
    if gold:
        parts.append("%d gold" % gold)
    if silver:
        parts.append("%d silver" % silver)
    if pennies or not parts:
        parts.append("%d copper" % pennies)
    if len(parts) == 1:
        return parts[0]
    if len(parts) == 2:
        return "%s and %s" % (parts[0], parts[1])
    return "%s, %s, and %s" % (parts[0], parts[1], parts[2])


def format_coins(copper):
    gold, rem = divmod(max(0, copper), GOLD)
    silver, pennies = divmod(rem, SILVER)
    parts = []
    if gold:
        parts.append("%d gold %s" % (gold, "coin" if gold == 1 else "coins"))
    if silver:
        parts.append("%d silver %s" % (silver, "penny" if silver == 1 else "pennies"))
    if pennies:
        parts.append("%d copper %s" % (pennies, "penny" if pennies == 1 else "pennies"))
    if not parts:
        return "0 copper"
    if len(parts) == 1:
        return parts[0]
    if len(parts) == 2:
        return "%s and %s" % (parts[0], parts[1])
    return "%s, %s, and %s" % (parts[0], parts[1], parts[2])


class World:
    def __init__(self, folder):
        seed = map_seed.read(folder)
        self.rooms = {room.id: room for room in seed.rooms}

    def room(self, number):
        return self.rooms[int(number)]

    def exits(self, room):
        out = {}
        for way in room.exits:
            if way.dir in DIRECTIONS and way.to and int(way.to[0]) in self.rooms:
                out[way.dir] = way
        return out


def direction_of(word):
    if not word:
        return ""
    return next((d for d in DIRECTIONS if d.startswith(word)), "")


class Session:
    def __init__(self, server, writer):
        self.server, self.writer = server, writer
        self.world = server.world
        self.state, self.room, self.position = "name", START_ROOM, "standing"
        self.gmcp_on = self.xml_on = False
        self.modules = set()
        self.partial, self.word = b"", ""
        self.page_size = DEFAULT_PAGE_SIZE
        self.load_character(CHARACTERS[CHARACTER.lower()])

    def load_character(self, profile):
        self.character = profile["name"]
        self.room, self.position = START_ROOM, "standing"
        self.open_doors = set()
        self.people, self.carried, self.worn, self.pile = [], list(profile["carried"]), list(profile["worn"]), {}
        self.spam = {}
        self.held, self.held_lines = set(), []
        self.hp, self.mana, self.moves = 52, 64, 126
        self.copper = profile["copper"]
        self.trophy_rows = profile["trophies"]
        self.practice_text = profile["practice"]
        self.pager = None
        self.practice_sessions = 5
        self.guild_progress = {
            "skills": [dict(row) for row in GUILD_SKILLS],
            "spells": [dict(row) for row in GUILD_SPELLS],
        }

    def write(self, data):
        if not self.writer.is_closing():
            self.writer.write(data)

    def say(self, words):
        self.write(wire.text(words))

    def show(self, words):
        self.say(escape(words) if self.xml_on else words)

    def package(self, name, payload=None):
        if self.gmcp_on:
            self.write(wire.gmcp(name, payload))

    def end_split(self, rest):
        self.write(rest)
        self.prompt()

    def end_prompt(self, words):
        if self.xml_on and self.state != "playing":
            words = "<prompt>%s</prompt>" % escape(words)
        self.write(wire.text(words) + bytes([wire.IAC, wire.GA]))

    def prompt(self):
        if self.state == "name":
            self.end_prompt(NAME_PROMPT)
        elif self.state == "password":
            self.write(wire.option(wire.WILL, wire.ECHO))
            self.end_prompt(PASSWORD_PROMPT)
        elif self.state == "menu":
            self.end_prompt("Account> ")
        elif self.state == "sure":
            self.end_prompt("Write yes to quit or no to keep playing> ")
        elif self.state == "playing":
            self.end_prompt("<prompt>*#&gt;</prompt>")

    def greet(self):
        self.write(GREETING)
        self.prompt()

    def take(self, kind, value):
        if kind == "option" and value == (wire.DO, wire.GMCP):
            self.gmcp_on = True
        elif kind == "option" and value == (wire.DO, wire.MCCP2):
            self.write(wire.block(wire.MCCP2, b""))
            self.writer.compress()
        elif kind == "option" and value[0] == wire.DO and value[1] not in (wire.GMCP, wire.ECHO, wire.MSSP):
            self.write(wire.option(wire.WONT, value[1]))
        elif kind == "block" and value[0] == wire.GMCP:
            self.take_package(*wire.package_of(value[1]))
        elif kind == "text":
            self.partial += value
            while b"\n" in self.partial:
                line, self.partial = self.partial.split(b"\n", 1)
                self.take_line(line.decode("utf-8", "replace").strip("\r"))

    def take_package(self, name, payload):
        if name in ("Core.Supports.Set", "Core.Supports.Add"):
            self.modules |= {str(m).split(" ")[0] for m in json.loads(payload or "[]")}
        elif name == "MUME.Client.XML":
            self.xml_on = bool(json.loads(payload or "{}").get("enable"))
            self.prompt()
        elif name == "Char.Login":
            fields = json.loads(payload)
            self.log_in(str(fields.get("name", "")), str(fields.get("password", "")))

    def take_line(self, line):
        getattr(self, "in_" + self.state)(line)

    def in_name(self, line):
        if line.strip().lower() == ACCOUNT:
            self.state = "password"
        else:
            self.say("\r\nNo character or account by that name.\r\n\r\n")
        self.prompt()

    def in_password(self, line):
        self.log_in(ACCOUNT, line)

    def log_in(self, name, password):
        self.write(wire.option(wire.WONT, wire.ECHO))
        if name.lower() != ACCOUNT or password != PASSWORD:
            self.server.refusals += 1
            self.say("\r\nWrong password.\r\n\r\n")
            self.prompt()
            return
        self.state = "menu"
        self.show("\r\n\r\n" + MENU)
        self.prompt()

    def in_menu(self, line):
        word, _, rest = line.strip().partition(" ")
        if word in ("list", "li"):
            rows = "".join("%-12s man eri  02  3 days Fornost  8 mths 13 days localhost\r\n" % profile["name"]
                           for profile in CHARACTERS.values())
            self.say('Characters in account "%s"\r\n' % ACCOUNT
                     + "Name         Rce Sub Lvl   Logon Area     Rent    Delete Host\r\n"
                     + rows + "\r\n")
        elif word in ("play", "pl"):
            profile = CHARACTERS.get(rest.strip().lower())
            if profile is not None:
                self.enter(profile)
                return
            self.say("You have no character by that name.\r\n")
        elif word == "menu":
            self.show(MENU)
        elif word == "quit":
            self.hang_up()
            return
        elif word:
            self.say("Unknown account command '%s'\r\n" % word)
        self.prompt()

    def enter(self, profile=None):
        self.load_character(profile or CHARACTERS[CHARACTER.lower()])
        self.state = "playing"
        self.say("\r\nWelcome to the land of Middle-earth. May your visit here be... interesting.\r\n\r\n")
        self.package("Char.Name", {"name": self.character, "fullname": self.character + " the Man"})
        self.package("Char.StatusVars", {"name": self.character, "level": 2, "race": "Man", "subrace": "Eriadorian"})
        self.vitals()
        self.arrive()

    def vitals(self):
        self.package("Char.Vitals", {"hp": self.hp, "maxhp": 52, "mana": self.mana, "maxmana": 64, "mp": self.moves,
                                     "maxmp": 126, "position": self.position, "mood": "normal", "opponent": None})

    def arrive(self, moved=""):
        room = self.world.room(self.room)
        if moved:
            self.package("Event.Moved", {"dir": moved})
            self.say('<movement dir="%s"/>' % moved)
        ways = {}
        for name, way in self.world.exits(room).items():
            if "HIDDEN" in way.door_flags:
                continue
            target = self.world.room(way.to[0])
            ways[name[0]] = {"id": int(target.server)} if target.server is not None else {}
            if "DOOR" in way.flags:
                ways[name[0]].update({"name": way.door_name or "door", "flags": [] if self.is_open(name) else ["closed"]})
        info = {"name": room.first("name", ""), "area": room.first("area", ""), "desc": room.first("description", ""),
                "environment": (room.first("terrain", "") or "").lower(), "exits": ways}
        if room.server is not None:
            info["id"] = int(room.server)
        self.package("Room.Info", info)
        self.package("Room.Chars.Set", self.people)
        self.look()

    def look(self):
        room = self.world.room(self.room)
        contents = "".join("%s lies here.\r\n" % thing.capitalize() for thing in self.pile.get(self.room, []))
        people = "".join("%s is standing here.\r\n" % escape(p["name"].capitalize()) for p in self.people)
        names = []
        for name, way in self.world.exits(room).items():
            if "HIDDEN" in way.door_flags:
                continue
            closed = "DOOR" in way.flags and not self.is_open(name)
            names.append("[%s]" % name if closed else name)
        self.say("<room><name>%s\r\n</name><description>%s</description>%s%s</room><exits>Exits: %s.\r\n</exits>\r\n" % (
            escape(room.first("name", "")), escape(room.first("description", "") or "").replace("\n", "\r\n"), escape(contents), people,
            ", ".join(names) or "none"))
        self.prompt()

    def is_open(self, name):
        return (self.room, name) in self.open_doors

    def interrupt(self, where, word):
        kept = self.spam.get(where)
        if kept and kept[0] == word:
            del self.spam[where]
            return kept[1]
        return ""

    def unasked(self, words):
        self.say("\r\n%s\r\n\r\n" % words)
        self.prompt()

    def answer(self, words):
        ahead, behind = self.interrupt("ahead", self.word), self.interrupt("behind", self.word)
        words = ("\r\n%s\r\n" % ahead if ahead else "") + words + ("\r\n%s" % behind if behind else "")
        lines = words.split("\r\n")
        if self.page_size > 0 and len(lines) > self.page_size:
            self.pager = {"lines": lines, "at": 0}
            self.send_page()
            return
        self.say(words + "\r\n\r\n")
        self.prompt()

    def send_page(self):
        lines, at = self.pager["lines"], self.pager["at"]
        end = min(len(lines), at + self.page_size)
        chunk = lines[at:end]
        if end >= len(lines):
            self.pager = None
            self.say("\r\n".join(chunk) + "\r\n\r\n")
            self.prompt()
            return
        self.pager["at"] = end
        self.say("\r\n".join(chunk) + "\r\n")
        self.end_prompt(PAGER_LINE % (end * 100 // len(lines)))

    def in_pager(self, line):
        choice = line.strip().lower()
        if choice == "":
            self.send_page()
            return
        if choice == "q":
            self.pager = None
            self.say("\r\n")
            self.prompt()
            return
        lines = self.pager["lines"]
        if choice == "b":
            self.pager["at"] = max(self.page_size, self.pager["at"] - self.page_size)
        if choice in ("r", "b"):
            at = self.pager["at"]
            start = max(0, at - self.page_size)
            self.say("\r\n".join(lines[start:at]) + "\r\n")
        at = self.pager["at"]
        self.end_prompt(PAGER_LINE % (at * 100 // len(lines)))

    def in_playing(self, line):
        if self.pager is not None:
            self.in_pager(line)
            return
        word, _, rest = line.strip().partition(" ")
        word = word.lower()
        rest = rest.strip() if word == "info" else rest.strip().lower()
        if not word:
            self.prompt()
            return
        if direction_of(word):
            self.walk(direction_of(word))
            return
        self.word = word
        before = self.interrupt("before", word)
        if before:
            self.unasked(before)
        act = COMMANDS.get(word)
        if act is None:
            self.answer("Arglebargle, glop-glyf!?!")
            return
        if word in self.held:
            self.held_lines.append((word, rest))
            return
        act(self, rest)

    def walk(self, name):
        way = self.world.exits(self.world.room(self.room)).get(name)
        if self.position != "standing":
            self.answer("Nah... You feel too relaxed to do that..")
        elif way is None or ("HIDDEN" in way.door_flags and not self.is_open(name)):
            self.answer("Alas, you cannot go that way...")
        elif "DOOR" in way.flags and not self.is_open(name):
            self.answer("The %s seems to be closed." % (way.door_name or "door"))
        else:
            self.room, self.people = int(way.to[0]), []
            self.moves = max(0, self.moves - 1)
            self.vitals()
            self.arrive(name)

    def turn_door(self, words, opening):
        parts = words.split()
        for name, way in self.world.exits(self.world.room(self.room)).items():
            if "DOOR" in way.flags and parts and parts[0] in ((way.door_name or "door").lower(), "exit") \
                    and (len(parts) < 2 or direction_of(parts[1]) == name):
                (self.open_doors.add if opening else self.open_doors.discard)((self.room, name))
                self.answer("Ok.")
                return
        self.answer("I see no %s here." % (parts[0] if parts else "door"))

    def settle(self, position, words):
        self.position = position
        self.vitals()
        self.answer(words)

    def move_thing(self, word, source, target, said):
        index, found = pick_item(source, word)
        if found is None:
            self.answer("You don't have that." if source is self.carried else "You don't see that here.")
            return
        source.pop(index)
        if target is self.carried:
            target.insert(0, found)
        else:
            target.append(found)
        self.answer(said % found)

    def rent(self):
        if "RENT" not in self.world.room(self.room).all("mobflag"):
            self.answer("You cannot rent here.")
            return
        self.say("An old innkeeper stores your stuff in the safe, and helps you into your chamber.\r\n\r\n")
        self.state = "menu"
        self.prompt()

    def offer(self):
        if "RENT" not in self.world.room(self.room).all("mobflag"):
            self.answer("There is no innkeeper here.")
            return
        self.answer(INN_OFFER)

    def shopkeeper(self):
        for person in self.people:
            low = person["name"].lower()
            if any(word in low for word in SHOPKEEPER_WORDS):
                return person["name"].capitalize()
        flags = self.world.room(self.room).all("mobflag")
        if "ARMOUR_SHOP" in flags:
            return "An armourer"
        if "WEAPON_SHOP" in flags:
            return "A weaponsmith"
        if "FOOD_SHOP" in flags:
            return "A grocer"
        if "PET_SHOP" in flags:
            return "A pet keeper"
        if any(flag == "SHOP" or flag.endswith("_SHOP") for flag in flags):
            return "A shopkeeper"
        return ""

    def shop_item(self, query):
        cleaned = query.strip().lstrip("#")
        if not cleaned:
            return None
        if cleaned.isdigit():
            number = int(cleaned)
            return next((item for item in SHOP_STOCK if item["number"] == number), None)
        return next((item for item in SHOP_STOCK if cleaned in item["singular"].lower() or cleaned in item["plural"].lower()), None)

    def sell_price(self, item_name):
        match = next((item for item in SHOP_STOCK if item["singular"] == item_name), None)
        return max(1, match["copper"] // 2) if match is not None else DEFAULT_SELL_COPPER

    def shop_list(self, rest):
        if not self.shopkeeper():
            self.answer("There is no shopkeeper here.")
            return
        items = [item for item in SHOP_STOCK if not rest or rest in item["plural"].lower() or rest in item["singular"].lower()]
        if not items:
            self.answer("There are no such things for sale.")
            return
        lines = ["You can buy:", ""]
        last_group = None
        for item in items:
            if last_group is not None and item["group"] != last_group:
                lines.append("-----")
            last_group = item["group"]
            lines.append("%4d. %s %s (%s, %s) up to %s." % (
                item["number"], item["count"], item["plural"], item["condition"], item["age"], item["price"]))
        self.answer("\r\n".join(lines))

    def shop_buy(self, rest):
        keeper = self.shopkeeper()
        if not keeper:
            self.answer("There is no shopkeeper here.")
            return
        item = self.shop_item(rest)
        if item is None:
            self.answer("There is no such thing for sale.")
            return
        if self.copper < item["copper"]:
            self.answer("%s tells you 'You can't afford it.'" % keeper)
            return
        self.copper -= item["copper"]
        self.carried.insert(0, item["singular"])
        self.answer("%s tells you 'That'll be %s, please.'\r\nYou now have %s." % (keeper, item["price"], item["singular"]))

    def shop_sell(self, rest):
        keeper = self.shopkeeper()
        if not keeper:
            self.answer("There is no shopkeeper here.")
            return
        index, found = pick_item(self.carried, rest)
        if found is None:
            self.answer("You don't have that.")
            return
        amount = self.sell_price(found)
        self.carried.pop(index)
        self.copper += amount
        self.answer("%s tells you 'Here you have %s for that.'\r\nYou sell %s." % (keeper, format_money(amount), found))

    def shop_value(self, rest):
        keeper = self.shopkeeper()
        if not keeper:
            self.answer("There is no shopkeeper here.")
            return
        _, found = pick_item(self.carried, rest)
        if found is None:
            self.answer("You don't have that.")
            return
        amount = self.sell_price(found)
        self.answer("%s tells you 'Well ... I wouldn't give more than %s for that.'" % (keeper, format_money(amount)))

    def shop_show(self, rest):
        keeper = self.shopkeeper()
        if not keeper:
            self.answer("There is no shopkeeper here.")
            return
        item = self.shop_item(rest)
        if item is None:
            self.answer("There is no such thing for sale.")
            return
        self.answer("%s shows you %s.\r\nIt is in %s condition and looks %s. The price is %s." % (
            keeper, item["singular"], item["condition"], item["age"], item["price"]))

    def guild_info(self):
        flags = self.world.room(self.room).all("mobflag")
        if not any(flag == "GUILD" or flag.endswith("_GUILD") for flag in flags):
            return "", ""
        if "MAGE_GUILD" in flags or "CLERIC_GUILD" in flags:
            return "Erestor", "spells"
        return "Glorfindel", "skills"

    def practice(self, rest):
        teacher, kind = self.guild_info()
        if not teacher:
            self.answer(self.practice_text)
            return
        rows = self.guild_progress[kind]
        unit = "spell" if kind == "spells" else "skill"
        if not rest:
            heading = "Spell" if kind == "spells" else "Skill"
            lines = [
                "You have %d practice sessions left." % self.practice_sessions,
                "%s can teach you the %s below." % (teacher, kind),
                "",
                "%-14sSessions  Knowledge  Difficulty  Advice" % heading,
            ]
            for row in rows:
                lines.append("%-16s%2d/%2d       %3d%%  %-12s%s" % (
                    row["name"], row["used"], row["most"], row["pct"], row["difficulty"], row["advice"]))
            self.answer("\r\n".join(lines))
            return
        if self.position != "standing":
            self.answer("You have to stand in order to practice anything.")
            return
        match = next((row for row in rows if row["name"].lower().startswith(rest)), None)
        if match is None:
            match = next((row for row in rows if rest in row["name"].lower()), None)
        if match is None or self.practice_sessions <= 0:
            self.answer("You do not seem to be able to practice now.")
            return
        if match["used"] >= match["most"]:
            self.answer("You need to be more experienced before practicing this %s further." % unit)
            return
        match["used"] += 1
        self.practice_sessions -= 1
        match["pct"] = min(100, match["pct"] + 15)
        self.answer("You took %d out of %d sessions in this %s. Your knowledge is now %d%%." % (
            match["used"], match["most"], unit, match["pct"]))

    def trophies(self, rest):
        rows = [row for row in self.trophy_rows if not rest or rest in row[2].lower()]
        lines = ["*** TROPHY *** (Kills, Knowledge, Name)", ""]
        for idx in range(0, len(rows), 2):
            pair = rows[idx:idx + 2]
            cells = ["%4d,%3d%%,  %-25s |" % (kills, pct, name) for kills, pct, name in pair]
            lines.append("".join(cells))
        total = sum(row[0] for row in rows)
        label = "Total matching kills" if rest else "Total kills"
        lines.append("")
        lines.append("%s: %d (%d distinct)." % (label, total, len(rows)))
        self.answer("\r\n".join(lines))

    def news(self, rest):
        parts = rest.split()
        if not parts or parts[0] in ("list", "ls", "unread"):
            posts = [post for post in NEWS_POSTS if "*" in post["flag"]]
            self.answer(self._format_news_list(posts))
            return
        if parts[0] == "tail":
            limit = int(parts[1]) if len(parts) >= 2 and parts[1].isdigit() else 20
            self.answer(self._format_news_list(NEWS_POSTS[-limit:]))
            return
        if parts[0] in ("whole", "all"):
            self.answer(self._format_news_list(NEWS_POSTS))
            return
        if parts[0] == "search":
            needle = " ".join(parts[1:]).strip()
            posts = [post for post in NEWS_POSTS if not needle or needle in post["title"].lower()
                     or needle in post["author"].lower() or needle in post["body"].lower()]
            if not posts:
                self.answer("News of Arda\r\nNo matching messages.")
                return
            self.answer(self._format_news_list(posts))
            return
        if parts[0] == "next":
            unread = next((post for post in NEWS_POSTS if "*" in post["flag"]), None)
            if unread is None:
                self.answer("There are no unread messages.")
                return
            self.answer(self._format_news_post(unread))
            return
        ref = parts[1] if parts[0] in ("read", "view") and len(parts) >= 2 else parts[0]
        ref = ref.lstrip("#")
        if ref.isdigit():
            post = next((p for p in NEWS_POSTS if p["number"] == int(ref)), None)
            if post is not None:
                self.answer(self._format_news_post(post))
                return
        self.answer("That message exists only within your imagination.")

    def _format_news_list(self, posts):
        lines = ["News of Arda"]
        for post in posts:
            lines.append("%d%s : %s (%s)" % (post["number"], post["flag"], post["title"], post["author"]))
        return "\r\n".join(lines)

    def _format_news_post(self, post):
        return "Message %d : %s (%s)\r\n\r\n%s" % (post["number"], post["title"], post["author"], post["body"])

    def quit(self):
        if self.carried:
            self.say("If you quit while carrying items, your character will remain linkless in the game for a period of time. "
                     "It is much safer to rent instead.\r\nDo you really want to risk going linkless to quit?\r\n\r\n")
            self.state = "sure"
            self.prompt()
            return
        self.leave()

    def in_sure(self, line):
        self.state = "playing"
        if line.strip().lower() == "yes":
            self.leave()
        else:
            self.prompt()

    def leave(self):
        self.say("Goodbye, friend. Come back soon!\r\n\r\n")
        self.hang_up()

    def hang_up(self):
        self.state = "gone"
        self.writer.close()

    def in_gone(self, line):
        pass

    def info(self, form):
        for sign, value in (("%l", "2"), ("%x", "4,477"), ("%X", "1,523"), ("%t", "11"), ("%T", "109")):
            form = form.replace(sign, value)
        if form:
            self.answer(form)
            return
        self.answer("You are a male Man.\r\nThis ranks you as %s the Man (level 2).\r\nYou have %s." % (
            self.character, format_coins(self.copper)))

    def inventory(self):
        self.answer("You are carrying:\r\n" + ("\r\n".join(self.carried) if self.carried else "Nothing."))

    def equipment(self):
        body = "\r\n".join(escape("%-20s %s" % (slot, item)) for slot, item in self.worn) if self.worn else "Nothing."
        self.answer("You are using:\r\n" + body)

    def examine(self, rest):
        if not rest:
            self.look()
            return
        self.answer("You see nothing special.")


COMMANDS = {
    "look": lambda s, rest: s.look(),
    "l": lambda s, rest: s.look(),
    "examine": lambda s, rest: s.examine(rest),
    "exa": lambda s, rest: s.examine(rest),
    "inventory": lambda s, rest: s.inventory(),
    "i": lambda s, rest: s.inventory(),
    "equipment": lambda s, rest: s.equipment(),
    "eq": lambda s, rest: s.equipment(),
    "score": lambda s, rest: s.answer("%d/52 hits, %d/64 mana, and %d/126 moves.\r\nYou have %s." % (
        s.hp, s.mana, s.moves, format_coins(s.copper))),
    "stat": lambda s, rest: s.answer("OB: 20%%, DB: 26%%, PB: 26%%, Armour: 19%%. Wimpy: 13. Mood: normal.\r\n"
                                     "Needed: 1,523 xp, 109 tp. Gold: %d. Alert: normal." % (s.copper // GOLD)),
    "info": lambda s, rest: s.info(rest),
    "change": lambda s, rest: s.answer("Ok." if rest == "viewer external" else "Arglebargle, glop-glyf!?!"),
    "prac": lambda s, rest: s.practice(rest),
    "practice": lambda s, rest: s.practice(rest),
    "offer": lambda s, rest: s.offer(),
    "list": lambda s, rest: s.shop_list(rest),
    "li": lambda s, rest: s.shop_list(rest),
    "buy": lambda s, rest: s.shop_buy(rest),
    "sell": lambda s, rest: s.shop_sell(rest),
    "value": lambda s, rest: s.shop_value(rest),
    "show": lambda s, rest: s.shop_show(rest),
    "trop": lambda s, rest: s.trophies(rest),
    "trophy": lambda s, rest: s.trophies(rest),
    "news": lambda s, rest: s.news(rest),
    "open": lambda s, rest: s.turn_door(rest, True),
    "close": lambda s, rest: s.turn_door(rest, False),
    "sit": lambda s, rest: s.settle("sitting", "You sit down."),
    "rest": lambda s, rest: s.settle("resting", "You sit down and rest your tired bones."),
    "sleep": lambda s, rest: s.settle("sleeping", "You go to sleep."),
    "stand": lambda s, rest: s.settle("standing", "You stand up."),
    "wake": lambda s, rest: s.settle("standing", "You wake, and stand up."),
    "say": lambda s, rest: s.answer("Ok."),
    "get": lambda s, rest: s.move_thing(rest, s.pile.setdefault(s.room, []), s.carried, "You get %s."),
    "drop": lambda s, rest: s.move_thing(rest, s.carried, s.pile.setdefault(s.room, []), "You drop %s."),
    "rent": lambda s, rest: s.rent(),
    "quit": lambda s, rest: s.quit(),
}


class StandIn:
    name = "stand-in"

    def __init__(self, folder):
        self.world = World(folder)
        self.session = None
        self.replay_task = None
        self.refusals = 0

    def cancel_replay(self):
        task = self.replay_task
        self.replay_task = None
        if task is not None and not task.done():
            task.cancel()
            return True
        return False

    async def serve(self, reader, writer, record):
        self.cancel_replay()
        session = Session(self, _Recorded(writer, record))
        self.session = session
        inbound = wire.Splitter()
        record.connected()
        session.greet()
        try:
            while session.state != "gone":
                data = await reader.read(65536)
                if not data:
                    break
                shown, masked = b"", False
                for kind, value in inbound.feed(data):
                    fields, seen = wire.describe(kind, value), wire.encode(kind, value)
                    if kind == "text" and session.state == "password":
                        fields = {"text": "<pass phrase>\r\n"}
                        seen, masked = fields["text"].encode("utf-8"), True
                    if fields.get("gmcp") == "Char.Login":
                        fields["payload"] = "<pass phrase>"
                        seen, masked = wire.block(wire.GMCP, b"Char.Login <pass phrase>"), True
                    shown += seen
                    record.add("client", fields)
                    session.take(kind, value)
                record.passed(TO_MUME, data, shown if masked else None)
                await writer.drain()
        finally:
            if self.session is session:
                self.cancel_replay()
                self.session = None

    def status(self):
        session = self.session
        if session is None:
            return {"client": "not connected", "refusals": self.refusals}
        room = self.world.room(session.room)
        return {"client": session.state, "room": session.room, "room_name": room.first("name", ""), "position": session.position,
                "gmcp": session.gmcp_on, "modules": sorted(session.modules), "refusals": self.refusals,
                "replaying": self.replay_task is not None and not self.replay_task.done()}

    def play(self, action, value):
        if action == "replay-stop":
            self.cancel_replay()
            return ""
        session = self.session
        if session is None:
            return "no client is connected to the stand-in"
        if action == "text":
            session.say(value.replace("\r\n", "\n").replace("\n", "\r\n") + "\r\n")
            session.prompt()
        elif action == "gmcp":
            name, payload = wire.package_of(value.encode("utf-8"))
            session.package(name, json.loads(payload) if payload else None)
        elif action == "person":
            person = {"id": 100 + len(session.people), "name": value, "type": "npc", "position": "standing"}
            session.people.append(person)
            session.package("Room.Chars.Add", person)
            session.unasked("%s has arrived from the north." % escape(value.capitalize()))
        elif action in ("before", "ahead", "behind"):
            word, _, words = value.partition(" ")
            if not words:
                return "world %s COMMAND LINE" % action
            session.spam[action] = (word, words)
        elif action == "room":
            if not value.isdigit() or int(value) not in self.world.rooms:
                return "no room %s on the map" % value
            session.room, session.people = int(value), []
            session.arrive()
        elif action == "page":
            if not value.isdigit():
                return "world page N: lines per page (0 disables the pager)"
            if session.pager is not None:
                return "cannot change page size while the pager is waiting"
            session.page_size = int(value)
        elif action == "hold":
            word = value.strip().lower()
            if not word:
                return "world hold COMMAND"
            session.held.add(word)
        elif action == "release":
            word = value.strip().lower()
            if word:
                session.held.discard(word)
                ready = [pair for pair in session.held_lines if pair[0] == word]
                session.held_lines = [pair for pair in session.held_lines if pair[0] != word]
            else:
                session.held.clear()
                ready, session.held_lines = session.held_lines, []
            for held_word, held_rest in ready:
                session.word = held_word
                COMMANDS[held_word](session, held_rest)
        elif action == "void":
            session.say(VOID + "\r\n")
            session.prompt()
        elif action == "split":
            joint, _, words = value.partition(" ")
            data = wire.text(words + "\r\n")
            if not joint.isdigit() or not 0 < int(joint) < len(data):
                return "world split N WORDS: the first read ends after N bytes"
            session.write(data[:int(joint)])
            asyncio.get_running_loop().call_later(SPLIT_S, session.end_split, data[int(joint):])
        elif action == "raw":
            session.write(bytes.fromhex(value))
        elif action == "drop-link":
            session.hang_up()
        elif action == "replay":
            return self.replay(value)
        else:
            return "unknown stand-in action %s (text, split, gmcp, person, room, page, hold, release, void, raw, drop-link, replay, replay-stop)" % action
        return ""

    def replay(self, value):
        try:
            path, speed, cap = replay.parse_args(value)
        except ValueError as error:
            return str(error)
        if not os.path.isfile(path):
            return "no recording at %s" % path
        self.cancel_replay()
        if replay.is_mov(path):
            try:
                events = replay.parse_mov(path)
            except ValueError as error:
                return str(error)
            task = asyncio.create_task(replay.run_mov(self.session, events, speed, cap))
            self.replay_task = task
            task.add_done_callback(lambda done: setattr(self, "replay_task", None) if self.replay_task is done else None)
            return ""
        with open(path, encoding="utf-8") as handle:
            for line in handle:
                entry = json.loads(line)
                if entry["from"] != "mume":
                    continue
                if "text" in entry:
                    self.session.write(wire.text(entry["text"]))
                elif "gmcp" in entry:
                    body = (entry["gmcp"] + " " + entry["payload"]).strip()
                    self.session.write(wire.block(wire.GMCP, body.encode("utf-8")))
                elif entry.get("telnet") == "GA":
                    self.session.write(bytes([wire.IAC, wire.GA]))
        return ""

    def line(self, words):
        return "the stand-in has no player of its own: send the line through the client"

    async def close(self):
        task = self.replay_task
        self.cancel_replay()
        if task is not None and not task.done():
            with contextlib.suppress(asyncio.CancelledError):
                await task
        if self.session is not None:
            self.session.hang_up()


class _Recorded:
    def __init__(self, writer, record):
        self.writer, self.record, self.seen, self.packing = writer, record, wire.Splitter(), None

    def compress(self):
        self.packing = self.packing or zlib.compressobj()

    def write(self, data):
        self.record.passed(FROM_MUME, data)
        for kind, value in self.seen.feed(data):
            self.record.add("mume", wire.describe(kind, value))
        self.writer.write(data if self.packing is None else self.packing.compress(data) + self.packing.flush(zlib.Z_SYNC_FLUSH))

    async def drain(self):
        if not self.writer.is_closing():
            await self.writer.drain()

    def is_closing(self):
        return self.writer.is_closing()

    def close(self):
        self.writer.close()
