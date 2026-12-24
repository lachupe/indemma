# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-24 — Rain, snow, lightning, lost rooms and the newest creatures no longer stop the game when they are first drawn.

## 2026-12-24 — Rock floors in caves, tunnels and mountains draw several times faster and start sooner.

## 2026-12-24 — Rivers, lakes and water in rooms draw two to five times faster on weak graphics chips: their waves come from one prepared picture instead of being worked out for every pixel.

## 2026-12-24 — The water and sea-bottom floors are warmed up before play, so no shader compiles when you first walk into the water.

## 2026-12-24 — The first start prepares the water floors in less time and memory.

## 2026-12-24 — Rock floors draw up to four times faster on weak graphics chips: their stone grain comes from one prepared noise tile instead of 55 noise calculations per pixel.

## 2026-12-24 — Arrows strike with four different sounds, and the stable has more life in it.

## 2026-12-24 — Recorded sounds for iron gates, portcullises, stables, frogs, owls, wolves, trolls, bears and the undead, and an arrow you hear fly in and strike.

## 2026-12-24 — Trolls, wolves and other creatures growl and mutter, arrows are heard striking, owls hoot in woods and hills on dry nights, gates and portcullises have their own sounds, and a death in a deathtrap ends in a falling scream.

## 2026-12-24 — The game no longer freezes for many seconds once after the world opens, while the land's ground is prepared.

## 2026-12-24 — While recording, any line on screen can be traced back to the bytes it came from: each read, the original text, the rules that changed it and where it was shown, all with times.

## 2026-12-24 — While recording, any line on screen can be traced back to the bytes it came from: each read, the original text, the rules that changed it and where it was shown, all with times.

## 2026-12-24 — A MUD client connected to the running game can also ask for MUME's own bytes, exactly as they came, with the pass phrase and account name masked.

## 2026-12-24 — A potion you quaff leaves your inventory list, and the weapon you put away when you draw another appears in it.

## 2026-12-24 — While several shaders compile together, the loading line says how many instead of naming one of them.

## 2026-12-24 — The game goes on preparing its shaders while its window is hidden or covered, and a shader counts as prepared only once it was really drawn.

## 2026-12-24 — Closing the game while it prepares its shaders no longer loses that work: the next start goes on with the shaders that are left.

## 2026-12-24 — After an update that changes shaders, the next start prepares them before the world opens, and the start after that is quick.

## 2026-12-24 — The game no longer stops for up to a second at a time while it prepares the walls after the world opens.

## 2026-12-24 — A cavern now counts as ready only when the rock and dark around it stand.

## 2026-12-24 — A town the game has let go of to save memory no longer keeps its walls in memory.

## 2026-12-24 — The forest test no longer fails on a busy machine: it waits until every tree chunk is finished.

## 2026-12-24 — Spider webs, hidden figures, glowing things and social pictures no longer stop the game for a moment the first time they are seen.

## 2026-12-24 — Hiding, sneaking, glowing and tinted figures no longer make the game stop to prepare a shader during play.

## 2026-12-24 — The remains of an inn, and every place without walls of its own, finish drawing instead of staying busy for ever.

## 2026-12-24 — The connection to MUME's wait is told to a text client only when a connect is waiting.

## 2026-12-24 — While the game prepares its shaders it does not connect to MUME yet; it says so and connects by itself when they are ready.

## 2026-12-24 — A game update can now reach Linux, Windows or macOS on its own while the other systems stay on the version they have.

## 2026-12-24 — Releasing the left mouse button always ends a map drag, and clicks still work.

## 2026-12-24 — In first person the bridge and houses above you stay solid when you look up from the water.

## 2026-12-24 — Releasing the left mouse button now always ends a map drag.

## 2026-12-24 — While the game loads, the progress line is a slim line at the top centre and no longer covers the fight buttons or the log.

## 2026-12-24 — Your health bar now turns green, yellow, orange and pulsing red as you get hurt, the same on the avatar and in a fight.

## 2026-12-24 — The game no longer opens while shaders are still compiling, and quitting during that step keeps the finished ones.

## 2026-12-24 — The game no longer opens while shaders are still compiling, and quitting during that step keeps the finished ones.

## 2026-12-24 — Graphics > Atlas > Auto starts at a closer zoom and shows hills, woods, water and roads much more strongly.

## 2026-12-24 — The river beside the worn trail and the dense forest (rooms 96 and 17534) now falls in two smaller steps instead of one tall one.

## 2026-12-24 — Only the stairs in room 60838 move off the side passage; the ladders near it stay where they were, and the bake stops if a way ever has no free place.

## 2026-12-24 — The stairs down in room 60838 are no longer buried under the cave floor beside them.

## 2026-12-24 — The bake makes the map's layout for the game once instead of three times and is about 20 seconds faster

## 2026-12-23 — Seen from inside a house through an open door, the land outside is as bright as when you stand in it.

## 2026-12-23 — The check of landed tickets sees changed particles, ground cover, mist, light, land, water and cave rock.

## 2026-12-23 — The sky now lightens faintly for a while before dawn and after dusk.

## 2026-12-23 — Refresh skills, shop and examine reads are no longer lost when the game answers quickly.

## 2026-12-23 — Assist is disabled while no group leader is known and sends nothing, instead of naming or sending an order to a guessed member.

## 2026-12-23 — The closed character sheet is no longer redrawn every second.

## 2026-12-23 — A release build no longer stops on leftover display locks or library stamps.

## 2026-12-23 — After you put something into a container or put on a ring, the inventory window never takes out or off another thing of the same word: it waits until the list is read again.

## 2026-12-23 — A lantern's glow no longer hangs in the air as a white ball when the building in front of you turns see-through.

## 2026-12-23 — The crack in the bank under Tharbad's stone bridge can be seen again.

## 2026-12-23 — Finished fixes of windows, the log, light and shaders are no longer set back to open because the rooms they were seen in did not change.

## 2026-12-23 — Finished fixes of windows, the log, light and shaders are no longer set back to open because the rooms they were seen in did not change.

## 2026-12-23 — The capture tool's own test now checks hidden layers in the very frames a picture is drawn from.

## 2026-12-23 — Finished fixes of windows, the log, light and shaders are no longer set back to open because the rooms they were seen in did not change.

## 2026-12-23 — The capture tool's own test now checks hidden layers in the very frames a picture is drawn from.

## 2026-12-23 — A still view no longer lays out its words and held sizes again in every frame.

## 2026-12-23 — Creatures are heard when they turn on you and now and then nearby, and arrows are heard in flight.

## 2026-12-23 — `#drive` works the client from its command line: press a button, a key, take a picture, hold the link. A tool that connects as another client may ask the same; the separate way in behind the developer options is gone.

## 2026-12-23 — The first start prepares the room floors in much less time and memory.

## 2026-12-23 — New sounds: items, coins, eating, drinking, doors, locks and thunder are heard, and more places, creatures and weather have their own sound.

## 2026-12-23 — Twenty of Bree's larger houses, the Bazaar and the Armour Shop among them, stand with their planned walls and roofs again.

## 2026-12-23 — The shader warm-up is no longer cut off after five minutes while it is still compiling.

## 2026-12-23 — The shader warm-up always runs before play. Only the launcher can turn it off, and a start that was stopped in it no longer switches it off for good.

## 2026-12-23 — Another text client on the same computer can connect to the running game (Settings, Connection & Proxy, off as shipped), and MMapper commands such as _open north and _timer countdown can be switched on there.

## 2026-12-23 — Updating a development checkout no longer skips its native libraries after a large update, and does not move the code under a running game.

## 2026-12-23 — The Mobile renderer no longer fails a draw every frame of the shader warm-up when the render scale is below 100 %.

## 2026-12-23 — Coming to a room with a wall painting no longer has to prepare its drawing during play.

## 2026-12-23 — A camera left far out over the open world comes back just as far out at the next start.

## 2026-12-23 — A rock face beside a room by a building now meets the floor drawn there, however soon the room is built.

## 2026-12-23 — Props built in code (bread shelves, key racks, baskets, cauldrons, hearths) use far fewer triangles.

## 2026-12-23 — Props built in code (bread shelves, key racks, baskets, cauldrons, hearths) use far fewer triangles.

## 2026-12-23 — Props built in code (bread shelves, key racks, baskets, cauldrons, hearths) use far fewer triangles.

## 2026-12-23 — Props built in code (bread shelves, key racks, baskets, cauldrons, hearths) use far fewer triangles.

## 2026-12-23 — Props built in code (bread shelves, key racks, baskets, cauldrons, hearths) use far fewer triangles.

## 2026-12-23 — Walls you are standing among are no longer thrown away and built again, which stopped the game for a moment.

## 2026-12-23 — A prop seen for the first time no longer stops the game to measure its shape; Loading measures them, about half a second longer.

## 2026-12-23 — A new quick text check (tools/text_check.py) names lint, layer, path, uid, tier, fact and architecture faults in seconds, before the gate.

## 2026-12-23 — tools/readings_skies.py no longer drops rooms silently when regenerating the skies; it refuses and names them.

## 2026-12-23 — Bushes of the ground cover keep their leafy shape when you look at them from near by, instead of turning into a few huge flat leaves.

## 2026-12-23 — The first look at a prop in a town no longer stops the game for a moment.

## 2026-12-23 — The land's still sea, shore surf and the mottle on bare ground are drawn on one fixed clock: no more jumps at the edges between land pieces, no shift when a piece is redrawn, one pattern with the far land beyond, and no doubled crests or mottle where the near land fades into the far.

## 2026-12-23 — The poor blackthorn, hawthorn and wild rose bushes are gone; hazel, juniper and bilberry stand in their places.

## 2026-12-23 — Barns, stables and the insides of trees are drawn with timber or living-wood walls instead of the town's stone.

## 2026-12-23 — A legend home beside a room two cells long now gets its house on the first free ground beyond it.

## 2026-12-23 — The two red barns of Fornost wear a muted red instead of terracotta.

## 2026-12-23 — A house with half its roof gone keeps its lid until its holes can be drawn, and a ruined room whose words see a ceiling keeps its roof.

## 2026-12-23 — Things in the rooms under Tharbad's north gate tower keep out of its walls, and it turns see-through only when it really stands before you.

## 2026-12-23 — Tharbad's north gate tower stands in the line of the city wall, which meets it on both sides, and the loose low walls outside the gate are gone.

## 2026-12-23 — Under a broken roof a heap of fallen timber lies on the floor.

## 2026-12-23 — The map rules describe how broken roofs are read and drawn.

## 2026-12-23 — With Discovery on, the holes of a broken roof are shut by a dark board until every room under it has been visited.

## 2026-12-23 — Broken roofs of generated houses show their holes, rafters and torn edges, and a roof half gone keeps one gable.

## 2026-12-23 — A house whose room text says its roof has holes, is half gone or has fallen in is read as such, and one without a roof no longer gets a solid lid.

## 2026-12-23 — The north gate of Tharbad is a full-size gate tower with a timber double gate in its passage, and the city wall joins it on both sides.

## 2026-12-23 — A gate tower turns see-through while your character stands in it or behind it, and planks and bars close its passage round the doors.

## 2026-12-23 — The hobbit home north of the Tranquil Grassy Park in Bree stands in a grassy hill one room wide with its door in the front wall, instead of a tiny cottage.

## 2026-12-23 — Preparing the walls' facts at start takes about 570 MB less memory.

## 2026-12-23 — A finished house in Bree closes each corner with a post from floor to wall top, also while Discovery hides the street beside it.

## 2026-12-23 — House corners beside a wall the street lays have one post, never two standing in each other.

## 2026-12-23 — House corners beside a wall the street lays are closed with a post, and the timbers of planned houses no longer flicker from afar.

## 2026-12-23 — The hobbit homes in Bree's park, in Archet and in four other places open by their own round door, with no plank gate loose in front; a hidden way into a house no longer shows as a gap in the hedge, fence or wood before it is found.

## 2026-12-23 — The foot of house walls no longer flickers where the foundation met the floor.

## 2026-12-23 — The hobbit homes in Bree's park, in Archet and in four other places open by their own round door; no plank gate stands loose in front of them.

## 2026-12-23 — Closed sides of rooms now stand at eye height, and fences are higher and thicker.

## 2026-12-23 — Where a hidden way's own room names a doorway but the room beyond has an ordinary door there, that door keeps its leaf and is seen from both rooms.

## 2026-12-23 — With Discovery on, an elven house beside a room you have not found has the whole roof of a house that stands alone, so neither its eave nor its ridge gives that room away.

## 2026-12-23 — A hidden way whose own room names a doorway or a hanging there now shows as that opening, not as a shut or covered door.

## 2026-12-23 — The Abandoned Building in Fornost no longer stands under a whole roof: its text says the roof has fallen in.

## 2026-12-23 — With Discovery on, an elven house whose own description names its hidden door no longer shows a painted shut door, and a door found at a room you do not know yet no longer changes the house beside it.

## 2026-12-23 — The sentry house over the river in Tharbad stands on its own floor.

## 2026-12-23 — With Discovery on, a known elven house has its eave and front windows also on a side where a room you have not found yet stands, so its outside no longer gives that room away.

## 2026-12-23 — In the Grey Havens the guards' house, the Spicy Swordfish, Armazac's home, the Grand Foyer with its lounge and the garrison each stand as one house under one roof once all their rooms are known.

## 2026-12-23 — With Discovery on, a hidden door on the ground floor of a two-storey elven house no longer shows as a filled arch, and such a house has its painted door too.

## 2026-12-23 — With Discovery on, an elven house whose doors are all hidden shows a painted shut door until you find one of them.

## 2026-12-23 — With Discovery on, a hidden door in an elven house you have not found no longer shows as a filled arch: the wall looks like any other side.

## 2026-12-23 — Roofs and gables of village houses no longer reach into a higher room beside them.

## 2026-12-23 — With Discovery on, 54 more hidden ways count their door as openly described by their own room, and 4 no longer do.

## 2026-12-23 — With Discovery on, the posts of a hidden gate no longer mark its place in a fence.

## 2026-12-23 — A hidden door shows only in the room whose own text names it; the room on the other side keeps its wall until the door is found.

## 2026-12-23 — With Discovery on, a town house whose doors are all hidden shows a painted shut door until you find one of them; then the painted one goes and the real door shows.

## 2026-12-23 — The hidden front door of a town house, once you know it, stands in the house's own timber frame, and a shop's counter and sign hang beside it.

## 2026-12-23 — With Discovery on, a town house you have not entered shows its finished walls, roof and front doors from the street; its rooms stay hidden.

## 2026-12-23 — The House of the Mirdain has its bronze doors and its silver doors

## 2026-12-23 — The doors of the House of the Mirdain are carved pairs that fill their pointed arches

## 2026-12-23 — The carving round the wide elven arches is clean

## 2026-12-23 — With Discovery on, a hidden door no longer looks over the hedge or the rocks in front of it, and that hedge is as high as its neighbours.

## 2026-12-23 — In Fornost, Olly's Tavern, the Crown of Arnor and the library each stand under one roof with their side rooms.

## 2026-12-23 — The doorways of the House of the Mirdain are wide elven arches

## 2026-12-23 — A door that is secret from one side no longer sticks out into the room it is secret from, and the room that knows it always shows its door.

## 2026-12-23 — With Discovery on, entering a room beside a hidden door you do not know is a little lighter: the room is no longer built twice.

## 2026-12-23 — With Discovery on, the pavement no longer stops before a hidden door you have not found, also at a house you have never entered.

## 2026-12-23 — Dwarven rooms whose words speak of carved, ancient or worn stone keep the stair that shows it.

## 2026-12-23 — With Discovery on, a house that hides a door shows a plain wall there, with its own timber and an unbroken pavement, until you find the door.

## 2026-12-23 — The plain door of the noble's house and the large door of the banqueting hall show from the rooms that describe them; a crack, an outline and a doorway behind branches stay hidden until found.

## 2026-12-23 — A secret door is shown only from the room whose text describes it; the room on the other side keeps its wall until the door is found.

## 2026-12-23 — Stairs in dwarven halls are carved dwarven stairs with low walls and newel posts.

## 2026-12-23 — A door that is secret from one side only is now drawn for the room that can see it, instead of an empty opening.

## 2026-12-23 — The archway between the Hall of Heroes and the Arched Assembly Hall stays as wide as it was.

## 2026-12-23 — Doors that a room's text plainly names, such as the Games Inn's in Tharbad and the grate of the Dunlending dog cage, are drawn from the start.

## 2026-12-23 — The House of the Mirdain below Ost-in-Edhil stands in white elven walls and columns instead of bare cut rock.

## 2026-12-23 — Dwarven tombs and halls whose words describe polished, carved or painted walls stand in dwarven stonework instead of bare cut rock: the tomb on the Ancient Broken Road, the Hall of Heroes, the crazed dwarves' halls and others.

## 2026-12-23 — Two Bree roofs no longer reach into the Shielded Balcony.

## 2026-12-23 — Fornost's circular temple is a stone building of its own, one room wide; the glade and the stair beside it keep their roof.

## 2026-12-23 — Fornost's circular temple is a stone building of its own beside an open glade.

## 2026-12-23 — The seer's lodging in Bree is a whole house with its gable to Mason Road.

## 2026-12-23 — Fornost's savoury tavern, house of merchants and herb shop are whole houses.
