---
status: current
checked: 2026-12-29
---
# Dwarven architecture

A dwarf cuts a hall out of a mountain and leaves the piers standing. Make that sequence visible. Give the eye a line from the foot of a pier, up two narrow grooves, across three projecting shoulders and into a great stone rib. The silhouette should identify the builders even with every lamp, statue and ornament removed.

## Start with a bay

Lay out the walking route, doors, stair wells, landings and sightlines first. Take one set of stations along the hall for the free piers, wall piers and roof ribs. A station is the centre line of a transverse slice through the building. In an ordinary straight hall two stations per 16 m cell give an 8 m pitch. Fit the end bays to the hall as a whole. A seam between map rooms has no architectural meaning.

1. Stand the two free piers to either side of the main walk. Across from them leave half piers in the side walls. Carry a rib across the tops of all four. Keep the centre of each bearing over its shaft, with no sliver of light between the stones.
2. Where a side door falls on a station, move the whole station or span the opening on two shoulders and a deep lintel. Preserve clear headroom through the full depth of the passage. A painted shadow above a column cannot carry a roof.
3. Carve the wall between piers as a single face with a low battered foot and a continuous shadow under the cornice. Cut the door, niche or upper gallery into that face. Keep galleries shallow and make balcony slabs return into masonry.
4. Spring a high, faceted vault from the outer bearings. The flat part visible between successive ribs belongs well above the galleries. Where the words name living rock, let a broken rock crown climb above the dressed walls. Keep that crown off the upper galleries, statues and their lamps.

### Measured starting points

These are design targets. Use the actual clearance, room text and authored plan for dimensions. The local room grid is 16 m. A 4.6 m change of storey measures travel between landings. It says nothing about the height of a free cavern.

| Place | Bay along route | Clear centre walk | Floor to crown | Where detail belongs |
| --- | --- | --- | --- | --- |
| House or craft lane | 4 m | 2.4–3.2 m | 4–6 m | Worn sill, shop recess, iron hooks, low bronze lamp |
| Guild or civic passage | 6–8 m | 4–6 m | 8–12 m | Paired jambs, side door and a recessed gallery |
| Processional hall | 8 m | 6–9 m | 14–20 m | Deep ribs, a single distant dais or ceremonial threshold |
| Ancient great way | 8–12 m | 6–10 m | 16–24 m | Deep-cut piers, rock beyond, guardians at a decision point |

An authored narrow shop turn stays narrow. A natural cavern gets a rock silhouette and visible depth into darkness. A wide worked hall needs both lateral aisles and a roof that can be read above them. Establish the volume before adding furniture.

## Carve one family of parts

Use the envelope already allowed by the wall or walk. Let W be the width of the whole pier at its bearing. For a standard 1.74 m freestanding pier the shaft takes 82% of W, about 1.43 m. A wall pier takes 72% of its envelope. Preserve the existing sockets when fitting shorter kit pieces.

- Clip the four shaft corners by 11% of the smaller shaft dimension. Cut two vertical channels into each exposed face. Set their axes 27.5% of the shaft width to either side of centre. Each is 6.5% of the face wide and about a third of the corner clip deep. Leave the broad central field for stone grain.
- At each end allow up to 24% of total height, capped at 1.25 m for a free pier and 0.85 m against a wall in the ordinary kit. From the shaft upward, the three square corbel courses take 25%, 33% and 42% of that allowance. Projection increases with each course. Below, a solid foot carries a narrow recess and one shoulder. Keep the foot and top within W.
- A doorway repeats the expanding shoulder in reverse. Use a straight lintel with two or three square returns under its ends. Set the jambs back from the lane, and line both reveals all the way through. Continue the opening through the actual shell. When the overhead view cuts away the mountain the doorway remains whole.
- Carry the profile along the stair cheek and turn it around the landing. The first and last riser must reach the walking surface. Keep a flat resting place at every mapped stop, including when a ramp continues beyond it.

## Stone, metal and light

At walking distance the large shapes come first, tooling second and jewellery last. Use iron-grey or warm grey local stone on broad planes, darker recesses and a fine rough edge catching grazing light. Show the bearing by the change of section. Show flag joints where paving is specified. Avoid brick courses, repeated small square tiles and continuous bands of unrelated symbols.

Use one emblem at a significant threshold. Omit repeated diamonds on capitals, balcony rails and every metre of lintel. Reserve inlays for the words of the room. Rubies sit flush in long cuts. The royal hall has black stone with fine irregular gold veins. Marble belongs on the ceremonial stairs. In ordinary halls bronze is a narrow return at the door or the bowl of a lamp.

Keep light sources close to the work they light. Warm lamps at hand height bring out the depth of a groove. A second, softer light can reveal the spring of the vault. Only show daylight where there is an opening. A dark cavern still needs separation between the near arch, the next pier and the far rock.

## The same builders in two eras

**Blue Mountains.** A working city has clean floor margins, recessed stalls, books and tools placed where they are used. Keep the central crossing clear. A carved jewel tree or a king’s seat owns its bay. Line the city memorial with sealed graves. The remote forgotten tomb keeps the six skeletons in its description.

**Moria.** Follow the [Moria art guide](../plan/moria-art.md) and ADR 0589. Use continuous worked stone except where the words name slabs, tiles or masonry. Keep granite neutral under neutral light. Carry its mineral grain through the surface and let the lamp supply warmth. Size guardians to their recess or landing, keeping the bridge and sightlines clear. Draw the complete construction first. At a major junction recess a severe guardian into a pier, tall enough to belong to the architecture. A figure around 7 m high is a good starting point in the fork. Set its feet on a real plinth. Match the silhouette, grip and weapon weight across a pair. Break one along a few oblique planes. Cut the fallen piece from the same sculpture, preserve dimensions and expose pale rough stone. The break should explain what fell, what still carries the roof and where the load went. Leave a readable route around the fall. Avoid a field of isolated decorative fragments.

## Review at eye height

Check from both entries and the junction. Then look obliquely up one pier and down the returning ramp. Reject any rib landing between piers, a column ending in air, a low horizontal band cutting a cavern, a cropped lintel, a passage blocked behind its front face, a reflected floor seam or a prop crossing the walk. Compare the same camera before and after the bake. For the Moria fork preserve the four previous cameras and the eastward view from the junction.

The hall and pillar rules follow ADRs 0186 and 0190, paving follows 0074, and Moria’s distinction between worked and natural rooms follows 0150 and 0456. The shared runtime profiles are in `src/runtime/rooms/dwarven_hall.gd`. The fitted stone pieces come from `tools/house_lab/dwarven_parts.py`.
