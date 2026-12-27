# Throw Simulator (Roblox, Luau)

A multiplayer Roblox simulator. You walk, run and jump through a lobby and twelve worlds,
lift weights, pick and buy food, and throw it from the platform as far down the valley as your
strength, timing, food and upgrades carry it. Animals come to food that lands in their world
or are won in challenges; they follow you, stand in your pens and make you better.

Everything is built from Parts, WedgeParts and UI objects in code: **there are no images,
meshes or sounds to upload.**

## Try it in Studio

1. Open `ThrowSimulator.rbxlx` in Roblox Studio (File > Open from File).
2. Press **Play**. The lobby is there after a short loading screen; the yellow arrow shows the
   first step.

## Put it on Roblox

1. File > **Publish to Roblox** and make a new experience.
2. **Server size 8.** In the Creator Dashboard open the experience > Places > this place >
   Access, and set Maximum Visitor Count to 8: the lobby has eight animal plots. Anyone above
   that can still play, but has no plot.
3. **Saving** works on live servers without any setting. To test it in Studio as well, turn on
   File > Experience Settings > Security > *Enable Studio Access to API Services*. Studio then
   uses the same saves as the live game.
4. **Who can play** is decided by Roblox: fill in Audience > Maturity & Compliance in the
   dashboard. For players under 16 there are further requirements for you and an evaluation of
   the game; the dashboard shows which apply to your account.

## Controls

| | Computer | Phone or tablet |
| --- | --- | --- |
| Walk, jump, look | WASD or arrows, Space, right mouse button and wheel | Roblox's own stick, jump button and camera |
| Choose what you hold | 1 to 6, or click the slot | Tap the slot |
| Lift the weight | Click, or hold the button down | Tap, or hold |
| Throw | Stand on the platform, click when the marker is high | Tap when the marker is high |
| Steer the food | A and D; S glides, W dives | Drag a finger |
| Shops, chests, portals, challenges | E | The button that appears |

You are never held in place: walk off the platform at any time, and after a throw you are where
you left yourself.

## What there is to do

| | |
| --- | --- |
| Throw | Strength x food x grip x timing decides the launch; the food then really flies, bounces and can be steered through rings, updraughts, springs and coins. |
| Train | Eight weights, five places to lift. Better places need more strength. |
| Food | Thirteen kinds. Pick it in the worlds or buy it; the carrot never runs out. Each has a flight quality and twenty levels. |
| Worlds | Forest, Savanna, Desert, Jungle, Ocean, Winter, Volcano, Ancient Ruins, Mythical Paradise, Nuclear Wasteland, Cursed Carnival, Eclipse Kingdom. One opens when you have thrown that far and paid for it. Each has its own terrain, plants, animals, landmark, chest, portal and challenge. |
| Animals | 25. One is a present, twelve come to food that lands near them (luck helps), twelve are won in challenges: hunts, climbs, lifts and target throws. Each gives a bonus while it follows you and coins while it is in your pen. Level them with coins and food; they turn gold at 10 and rainbow at 20. |
| Workshop | Nine upgrades: throw power, steering, ring speed, luck, meter speed, bag, pickup reach, running, followers. |
| 100x LUCK | Uses a rainbow carrot on the next throw. Every third quest gives one. |
| Quests, awards | Six first steps, then three quests at a time; eight awards with several tiers. |
| Leaderboards | Longest throw, strength and animals, kept across all servers. |

The server decides every result and owns coins, food, prices and saves; the client only asks,
and requests that are too fast, too far away or too good are refused. A session lock keeps two
servers from writing the same save. If saving is not possible the player is told so.

Pace, from simulated players who play without a break: the second world after about 5 minutes,
all twelve after 4.5 to 7.5 hours, all 25 animals after about the same
(`npm run economy`). To change it, change the prices in `Data.luau` and the strengths in
`Rules.luau`, and run that again.

With Rojo: `rojo serve` in this folder, or `rojo build -o ThrowSimulator.rbxlx`.

## Where things are

| Folder | In the game | What it does |
| --- | --- | --- |
| `src/server` | ServerScriptService | Profiles and saving, throws, shops, quests, challenges, leaderboards |
| `src/client` | StarterPlayerScripts | Map streaming, throwing and flight, training, food, followers, pens |
| `src/gui` | StarterGui | Everything on the screen |
| `src/shared` | ReplicatedStorage | Data, rules, map, models |

| To change | File |
| --- | --- |
| **Worlds, food, animals, upgrades, weights, quests, challenges** | `shared/Data.luau` |
| **How far strength throws, prices per level, rewards** | `shared/Rules.luau` |
| How food flies | `shared/Flight.luau` |
| Where everything stands | `shared/Layout.luau` |
| Lobby | `shared/Lobby.luau`, `shared/Folk.luau` |
| Valley, plants and buildings of each world | `shared/World.luau`, `shared/Trench.luau`, `shared/Zones.luau`, `shared/ZoneProps.luau`, `shared/Landmarks.luau`, `shared/Kingdom.luau` |
| Animal and food models | `shared/Beasts.luau`, `shared/Aurochs.luau`, `shared/Foods.luau` |
| Drawn icons | `shared/Icons.luau` |
| Sounds | `shared/Sounds.luau` |
| Meter, luck plaque / shops and bag / quest list and menu | `gui/Aim.luau` / `gui/Windows.luau` / `gui/Around.luau` |
| View distance, build speed, haze | `shared/Config.luau` |

## Checks without Studio

`preview/` runs the same Luau source against a strict copy of the Roblox API and draws it
in a browser. Unknown properties, wrong types and read-only writes raise errors.

    cd preview && npm install
    npm run check       # plays the game: newcomer, shops, every world and challenge on foot, touch, slow device
    npm run server      # server rules, cheating clients, saving, outages, full server
    npm run economy     # hours of play at full speed
    npm run pictures    # stills into preview/shots (needs playwright)
    npm run build       # dist/index.html, playable

## Not verified

The game was played and compared with the reference pictures in that preview, not in Studio
and not on Roblox's servers. Look at these first:

- Saving and leaderboards were tested against a stand-in for DataStoreService. Publish, play,
  leave, rejoin.
- Walking, jumping and climbing were tested with a simple copy of Roblox's character physics.
  Try the climbs in the Jungle, Volcano and Mythical Paradise.
- Sounds use files that ship with the Roblox client (`rbxasset://sounds/...`). If one is
  missing there is only a warning in the output; put your own id in `Sounds.luau`.
- Studio's own lighting, Neon glow and text rendering will differ slightly.
- Speed on real phones. If a device struggles, lower `Config.SIGHT_TOUCH` and
  `Config.SIGHT_SMALL_TOUCH`.
- Distance haze is made of see-through sheets in front of the camera. If they sort
  wrongly, set `Config.HAZE = false`.
