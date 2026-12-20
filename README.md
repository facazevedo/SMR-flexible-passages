# Flexible Passages

A Surviving Mars Relaunched mod for flexible dome passage placement.
Left-click anchors a passage to a tile; right-click undoes the last anchor point.
Vanilla restrictions still apply to sharp bends, passage length, terrain,
objects, and reserved space.

## Install

Copy `metadata.lua`, `items.lua`, `Code/`, `Localization/` and
`Images/final_composed.jpg` (the preview image; the other images are
repository artwork only) into:

```text
%AppData%\Surviving Mars Relaunched\Mods\flexible-passages
```

Enable Flexible Passages in the game's mod manager, then quit and restart
the game to clear cached data.

## Options

The mod's settings are under **Options > Mods > Flexible Passages**. The Mods
button is shared with the author's other mods; each mod adds itself to it and
the list stays sorted A to Z. The first entry, **Info**, describes the mod.
**Flexible passage anchors** is on by default; turn it off to place passages
the vanilla way without disabling the mod. The choice is stored in the
account's options, not in saved games.

Text is translated into every official game language: English, Brazilian
Portuguese, French, German, Polish, Russian, Simplified Chinese, Spanish and
Turkish (`Localization/`).

## Saves

The mod stores nothing in saved games and is marked optional, so a save made
with it loads without it and without a missing-mod prompt. Passages built with
it remain as ordinary passages.

## Version and compatibility

Current release: metadata version **17**, runtime **1.1.0**, for
Surviving Mars Relaunched **1.2.1** (Lua revision 413407) on Windows, with
Machine Utopia, Feeding the Future and Interplanetary Codex.
[COMPATIBILITY.md](COMPATIBILITY.md) records the scope of those checks.

Debug logging is disabled by default. Feature and diagnostic flags are in
`Code/fp_config.lua`; runtime version information is in `Code/fp_version.lua`.

## Tests

From the repository root, run:

```text
lua tests/compatibility_spec.lua
lua tests/fp_construction_spec.lua
lua tests/fp_localization_spec.lua
```

The regression checks cover class initialization, reapplication, restoration,
feature flags, the Options toggle, duplicate installed copies, missing APIs,
wrapper ownership, unload, and code reload. The construction checks cover the
inactive starting-point state, snapped anchors, duplicate points, placement
restrictions, length limits, native completion, other construction modes, and
disabling snapping/the mod. The localization checks cover every translation
table, its IDs and tags, and the metadata load order.

`scenarios/flexible_passages.lua` holds in-game scenarios for the local
smr-harness test driver: a bent passage built through the
native tool, the Options > Mods UI in every language, and the optional save
metadata:

```text
smr test --instance flexible-passages --project .
```

`tests/game_compatibility.lua` contains reversible lifecycle checks for a
disposable game session.
## Feedback and history

Report problems through [GitHub issues](https://github.com/facazevedo/SMR-flexible-passages/issues)
or [anonymous feedback](https://smr-mods-feedback.fredware.app).

The mod and its Git history were moved from
[surviving-mars-relaunched-mods](https://github.com/facazevedo/surviving-mars-relaunched-mods).
The repository also preserves the additional artwork from the local mod folder.

Licensed under the [MIT License](LICENSE).
