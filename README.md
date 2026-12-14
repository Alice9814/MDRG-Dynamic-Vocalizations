# MDRG – Dynamic Vocalizations

Native Lua mod for **My Dystopian Robot Girlfriend** (MDRG).

This project targets the game's native Lua modding API. It does **not** use MelonLoader, C#, DLLs, Proton, or Wine.

## Compatibility

- Tested target: MDRG 0.97.12 (initial development target).
- Lua runtime: MoonSharp / Lua 5.2 compatibility.
- Minimum game version declared by the mod: 0.97.1, because the live character-state API used by the planned vocalization system is documented from that version onward.

## Planned features

- Reactive vocalizations driven by the character's live state.
- Separate audio pools for different states and intensity levels.
- Randomized playback with repetition control.
- Dynamic breathing and cooldowns.
- Defensive API access so missing or unavailable game members do not crash the mod.
- Optional configuration.

## Repository layout

```
mod.json       MDRG native mod manifest
main.lua       Lua entry point
sounds/        User-provided .ogg audio files (added when available)
```

## Development status

Initial project scaffold. Audio assets and live in-game validation are still pending.

## Installation (Linux)

The packaged mod ZIP will be installed in:

```
~/.config/unity3d/IncontinentCell/My Dystopian Robot Girlfriend/Mods/
```

The ZIP must contain `mod.json`, `main.lua`, and the `sounds/` directory directly at its root (not inside an extra enclosing folder).

After replacing an installed ZIP, remove the matching extracted cache directory under `ModsWorking/<guid>/` so the game extracts the updated package.

## Audio assets

No audio from another mod is bundled in this repository. Audio files will be added only when supplied or when their redistribution permissions are confirmed.
