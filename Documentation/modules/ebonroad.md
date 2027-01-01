# 📖 EbonRoad

**Module of EbonAPI** (it has EbonAPI's version) · needs AutoCallboard · made for ProjectEbonhold 37

On the ground, EbonRoad makes the arrow of [AutoCallboard](autocallboard.md#the-arrow) follow the fastest way to its target, instead of pointing straight at it.

## Getting started

1. Turn on AutoCallboard and EbonRoad (**ACB-EbonRoad** in the list) in the EbonAPI window, tab **Addons**, then reload the interface.
2. Follow a contract, a quest or a route as usual.

The arrow looks about 40 yards ahead along the way, so it turns with the road instead of jumping from one bend to the next. When the way ahead is open and straight, it points at the next turn. The distance under it is still the distance to the target.

## The way on the ground

A stream of light lies on the ground and shows the next 65 yards of the way. It starts a few steps in front of you, and flows toward your target. Its color is the opposite of the color of the ground, and changes with it, so that it stands out on grass, sand or snow. The arrow stays on screen.

Its settings are in those of AutoCallboard, box **Travel and portals**:

| Setting | What it does |
|---|---|
| **Draw the path on the ground** | On by default. When it is off, nothing is drawn |
| **Opacity** | From 10 % (almost transparent) to 100 %. 50 % by default |
| **Animation speed** | From 0 % (still) to 200 %. 100 % by default |
| **Quality** | Low, medium or high (by default). The lower it is, the fewer images the game has to draw |

The stream is hidden in flight, on a flight path, and wherever the arrow keeps the straight line.

## The way it chooses

The way is the fastest one, not the shortest. EbonRoad knows where you can walk, swim, drop and take a lift on Kalimdor, the Eastern Kingdoms, Outland and Northrend, and compares the time each way takes:

- it goes around the mountains, through the passes, the tunnels and over the bridges;
- it swims across a lake only when that is faster than running around it;
- it takes the lifts, and the portals that stay on the same continent, such as the one of Darnassus;
- it never sends you through lava or into the deep ocean.

It does not avoid enemies: that part is yours.

If you leave the way, the arrow finds you a new one.

## Your speeds

A mount, a talent or an enchantment changes what is fastest. EbonRoad learns your speeds while you play, for each character: a few seconds on foot, mounted and swimming are enough. Until then, it uses the normal speeds of the game.

## Known limits

- In flight, in instances and on the other maps, the arrow keeps the straight line.
- A long way takes a few seconds to work out. The arrow points straight at the target meanwhile.
- The boats, the zeppelins and the portals between continents are not used, nor are the gondolas of the Howling Fjord.
- The time of a lift counts an average wait.
- The stream is drawn over the picture of the game: you see it through walls and hills. On a rough slope, it can float a little above the ground or sink into it.

## License

The places of the lifts and of the portals come from [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk) (GPL v2): the files `0.lua`, `1.lua`, `530.lua` and `571.lua` of `Maps` are under that license, in `Maps/LICENSE.txt`. The rest of EbonRoad has the license of EbonAPI.

## See also

- [AutoCallboard](autocallboard.md#the-arrow): what the arrow points at, and its settings.
