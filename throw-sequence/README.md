# Throw sequence (Roblox, Luau)

The aiming screen, the throw, the flight through 19 areas, the landing and the
"CROWNBREAKER AUROCHS" reveal, timed to the reference recording. Everything is built
from Parts, WedgeParts and UI objects in code: **there are no images, meshes or sounds
to upload.**

## Run it

1. Open `ThrowSequence.rbxlx` in Roblox Studio (File > Open from File).
2. Press **Play**. Click, tap or press Space to throw. It returns to aiming by itself.

`P` plays the fixed run: same marker sweep, same click, same result. To repeat it for
ever, tick the `ThrowPreview` attribute on Workspace.

With Rojo: `rojo serve` in this folder, or `rojo build -o ThrowSequence.rbxlx`.

### Into an existing game

Put `src/shared` in `ReplicatedStorage` as a folder named `ThrowSequence`, and
`src/client` in `StarterPlayerScripts`. The sequence takes over the camera and lighting
of the player who runs it, so start it (`Director.start()`) only in its own place or when
that is what you want. `Players.CharacterAutoLoads` is off in this place.

## Where things are

| To change | File in `src/shared` |
| --- | --- |
| Opening camera, light, haze, build speed | `Config.luau` |
| Every time, count and camera key | `Timeline.luau` (30 frames a second, click = 30) |
| Order of events, wind-up poses | `Director.luau` |
| Aiming HUD / flight HUD / reveal text | `OpeningHud.luau`, `FlightHud.luau`, `RevealHud.luau` |
| Drawn icons | `Icons.luau` |
| Area colours / area props | `Zones.luau`, `ZoneProps.luau` |
| Trench and studs | `Trench.luau` |
| Avatar, container, creature | `Avatar.luau`, `Vessel.luau`, `Aurochs.luau` |
| Plaza behind the platform, kingdom model | `Plaza.luau`, `Kingdom.luau` |
| Clovers, confetti, rings, flashes | `Fx.luau` |

## Checks without Studio

`preview/` runs the same Luau source against a strict copy of the Roblox API and draws it
in a browser. Unknown properties, wrong types and read-only writes raise errors.

    cd preview && npm install
    npm run check     # two full throws, fixed run twice, resizing, 10 frames a second
    npm run frames    # stills into preview/shots
    npm run build     # dist/index.html, playable

## Not verified

This was compared with the recording in that preview, not in Studio. Look at these first:

- Studio's own lighting, Neon glow and text rendering will differ slightly.
- The world is about 100,000 parts on desktop. If a device struggles, lower
  `Config.RELIEF_LEFT` / `RELIEF_RIGHT` (small studs) towards 0.
- Distance haze is made of see-through sheets in front of the camera. If they sort
  wrongly, set `Config.HAZE = false`.
