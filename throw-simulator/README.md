# Throw simulator (Roblox, Luau)

A complete multiplayer Roblox game around the throw from the reference recording: stop the
meter, throw the container down a studded trench through 19 areas, and see which of 18
creatures you get. Creatures stand in your pens and earn cash; cash buys strength, luck,
pens and carrots; rebirths start you over with more of everything. Progress is saved.

Everything is built from Parts, WedgeParts and UI objects in code: **there are no images,
meshes or sounds to upload.**

## Try it in Studio

1. Open `ThrowSequence.rbxlx` in Roblox Studio (File > Open from File).
2. Press **Play**. Click, tap or press Space to throw.

`P` (Studio only) plays the fixed run from the recording: same marker sweep, same click,
same result, nothing saved. To repeat it for ever, tick the `ThrowPreview` attribute on
Workspace.

## Put it on Roblox

1. File > **Publish to Roblox** and make a new experience.
2. **Server size 6.** In the Creator Dashboard open the experience > Places > this place >
   Access, and set Maximum Visitor Count to 6: the plaza has six plots. Anyone above that
   can still throw, but has no plot.
3. **Saving** works on live servers without any setting. To test it in Studio as well, turn on
   File > Experience Settings > Security > *Enable Studio Access to API Services*. Studio then
   uses the same saves as the live game.
4. **Who can play** is decided by Roblox: fill in Audience > Maturity & Compliance in the
   dashboard. For players under 16 there are further requirements for you and an evaluation of
   the game; the dashboard shows which apply to your account.

## How it plays

| | |
| --- | --- |
| Throw | Stop the marker near the top. More power and more strength go further; further means more luck. |
| Odds | "1 in N", divided by your luck (distance x charm x rebirths, and x100 with a carrot). |
| Colours | Gold x1.5, ruby x2, diamond x3, rainbow x5 income. |
| Pens | Three to start with, eight at most. The best creatures are put in by themselves; spares can be sold. |
| Shop | Strong Arm (strength per throw), Lucky Charm, More Pens, Lucky Carrot. |
| Carrots | The 100x LUCK plaque switches between using and saving them. One is free every 25 throws. |
| Rebirth | Resets cash, strength, arm and charm. Keeps creatures, pens and carrots. Income +100%, luck +50%. |
| Plaza | Walk about, see everybody's pens, step on the pads. The gate leads back to throwing. |
| Away | Half the income for up to 8 hours. |

The server rolls every result and owns cash, prices and saves. The client only asks.
A session lock keeps two servers from writing the same save, and if saving is not possible
the player is told so.

Pace, from 240 simulated players who throw without a break and hit a perfect 45% of the time:
end of the lane after about 36 minutes, first rebirth after 80 to 95, and half of them have
the aurochs after 16 to 18 hours of play (`preview/tools/economy.mjs`). To change it, change
the prices and incomes in `Rules.luau` and run that again.

With Rojo: `rojo serve` in this folder, or `rojo build -o ThrowSequence.rbxlx`.

## Where things are

| To change | File in `src/shared` |
| --- | --- |
| **Creatures, odds, income, prices, rebirths** | `Rules.luau` |
| Creature models | `Beasts.luau`, `Aurochs.luau` |
| Plaza look / its measurements, pads and walls | `Hub.luau`, `HubLayout.luau` |
| Cash, menu buttons, windows, notices | `GameHud.luau` |
| What happens when (client) | `Game.luau` |
| Sounds | `Sounds.luau` |
| Opening camera, light, haze, build speed | `Config.luau` |
| Every time, count and camera key | `Timeline.luau` (30 frames a second, click = 30) |
| The throw: order of events, landing place, wind-up poses | `Director.luau` |
| Aiming HUD / flight HUD / reveal text | `OpeningHud.luau`, `FlightHud.luau`, `RevealHud.luau` |
| Drawn icons | `Icons.luau` |
| Area colours / area props | `Zones.luau`, `ZoneProps.luau` |
| Trench and studs | `Trench.luau` |
| Avatar, container | `Avatar.luau`, `Vessel.luau` |
| Plaza behind the platform, kingdom model | `Plaza.luau`, `Kingdom.luau` |
| Clovers, confetti, rings, flashes | `Fx.luau` |

The server is `src/server`: `ThrowServer.server.luau` (requests, income, plots) and
`Store.luau` (saves).

## Checks without Studio

`preview/` runs the same Luau source against a strict copy of the Roblox API and draws it
in a browser. Unknown properties, wrong types and read-only writes raise errors.

    cd preview && npm install
    npm run check     # client: real throws, shop, plaza, phone, slow device, silent server, fixed run
    npm run server    # server: odds, prices, cheating clients, saving, failures, full server
    npm run economy   # plays the game through at full speed and prints the milestones
    npm run frames    # stills into preview/shots
    npm run build     # dist/index.html, playable

## Not verified

The throw was compared with the recording, and the game played, in that preview, not in
Studio and not on Roblox's servers. Look at these first:

- Saving was tested against a stand-in for DataStoreService. Publish, play, leave, rejoin.
- Sounds use files that ship with the Roblox client (`rbxasset://sounds/...`). If one is
  missing there is only a warning in the output; put your own id in `Sounds.luau`.
- Studio's own lighting, Neon glow and text rendering will differ slightly.
- The world is about 100,000 parts on desktop. If a device struggles, lower
  `Config.RELIEF_LEFT` / `RELIEF_RIGHT` (small studs) towards 0.
- Distance haze is made of see-through sheets in front of the camera. If they sort
  wrongly, set `Config.HAZE = false`.
