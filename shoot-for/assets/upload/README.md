# Manual uploads

The game runs with none of these. Each has a working fallback, so uploading is optional.

| File | What it is | Where the ID goes | Without it |
|---|---|---|---|
| `stud.png` | Stud relief tile (256 × 256, transparent) | `Config.Assets.StudTexture` in `src/shared/Config.luau`, as `rbxassetid://<your id>` | The client paints the same stud at runtime with `EditableImage`. If the experience does not allow that API, surfaces are smooth and everything else works. |

## Sounds

There are no uploaded sounds. Every effect is layered from the sound files that ship inside the
Roblox client (`rbxasset://sounds/...`), re-pitched and shaped in `src/client/Audio.luau`. They are
functional stand-ins: a real sound pass is the upgrade that would add the most. To use your own
recordings, upload them and replace the `rbxasset://` paths in that one file.

## Animations

There are no animation assets. Creatures, rifles and arms are animated in code
(`Poses.luau`, `WeaponAnim.luau`, `Gunner.luau`), so nothing needs uploading.
