# SHOOT FOR!

A sniper-safari for Roblox: scope in from your own deck, fire a harmless capture round down a giant
studded valley, ride along with it, and watch what you caught grow. Captured creatures live on your
lawn and earn the coins for better rifles and further biomes.

![Six frames of the game](docs/preview.jpg)

*Frames from the test emulator drawn by an offline renderer, not Studio screenshots. The shop, index and reveal frames use test data.*

## Open it

1. Open `build/ShootFor.rbxl` in Roblox Studio and press Play.
2. To publish: File > Publish to Roblox, then in Experience Settings
   - set the maximum number of players to **6** (there are six decks),
   - Security: turn on **Enable Studio Access to API Services** if you want saving while testing in Studio,
   - Security: allow **Mesh / Image APIs**, or upload `assets/upload/stud.png` instead (see `assets/upload/README.md`).

## Controls

| | Mouse and keyboard | Gamepad | Touch |
|---|---|---|---|
| Scope | Right click or Q | LT | Scope button |
| Fire | Left click | RT | Fire button |
| Reload boost | R while the bar crosses the gold zone | X | Reload button |
| Zoom | Wheel, E / Z | D-pad up / down | Pinch, + / - |
| Steady breath | Shift | L3 | |
| Shop, Bag, Index | G, F, C | Y | HUD buttons |

## How it is built

The map, creatures and rifles are written as code in `art/` and baked into `assets/baked/`.

```
art/      models and map          src/shared/   data and rules both sides use
tools/    bake + previews         src/server/   authority: shots, creatures, economy, saves
tests/    emulator + playtests    src/client/   camera, animation, effects, UI
```

The client only asks. The server simulates every creature, replays each shot against where the
creature was at that moment, rolls the size, pays the coins and saves. Tuning lives in
`Config`, `Weapons`, `Creatures`, `World` and `Skill` under `src/shared/`.

Rebuild after a change (needs [Rojo](https://rojo.space) 7.6 and [Lune](https://lune-org.github.io/docs) 0.10):

```
lune run tools/bake.luau
rojo build -o build/ShootFor.rbxl
```

## Tests

`tests/run.sh` loads the built place into an emulator of the Roblox API, joins players who press
real buttons and aim with real input, and fails on any script error. `tests/run.sh deferred` repeats it
with deferred signals.

This is **not** the Roblox engine. It does not cover physics, real rendering and lighting, sound,
frame rate, or real network conditions. Check those in Studio, first on this list:

- [ ] Frame rate on a phone (about 9,900 map parts; Settings has Low / Medium / High)
- [ ] Sound balance
- [ ] Shadows and atmosphere across the valley
- [ ] Arms holding the rifle on your own avatar, R6 and R15
- [ ] Two real players in one server
