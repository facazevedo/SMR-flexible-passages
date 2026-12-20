# Compatibility with Surviving Mars Relaunched 1.2.1

## December 19 update: game 1.2.1, DLCs, Options and translations

Metadata version **15**, runtime **1.1.0**, published on December 19 with
the game's mod-editor upload, keeping the descriptions already on both sites:

- **Paradox Mods:** package version 15, Paradox upload version 3.
- **Steam Workshop:** package version 16, because the editor saves the mod
  after a Paradox upload and adds 1 to `version`. Only `version`,
  `METADATA_VERSION` and the editor's bookkeeping fields differ from 15.
- **Republished the same day** so that Paradox shows a plain version number:
  package version 16 on Paradox (upload version 4, label "16"), and package
  version 17 on Steam. The game's uploader would otherwise send
  "major.minor-revision", for example "0.00-015". The code is unchanged
  apart from `METADATA_VERSION`.
### Published copies

Before this update the repository (v14) was compared with the published copies:

- **Steam Workshop** item 3755970210: the published package was downloaded
  and unpacked in a game session. All 15 files match repository v14 byte for
  byte, apart from line endings in `metadata.lua`.
- **Paradox Mods** item 146318: the listing shows upload version 2, which
  matches `pdx_version`, with display version 13. The editor raised `version`
  to 14 only at the later Steam upload, and the code is the same. The Paradox
  package was not downloaded, because that subscribes the account.

### Changes

- **Options > Mods > Flexible Passages.** The mod adds itself to the shared
  Mods button, creating it if no other mod has. The list is sorted A to Z,
  and the sort keeps working when other mods add rows and sort hooks. The
  page starts with **Info** (the mod's description) and has one checkbox,
  **Flexible passage anchors**, which removes or reinstalls the passage-tool
  patches on Apply. The value is stored in account options
  (`GetAccountStorageOptionValue`; mods cannot read `AccountStorage` directly).
- **Translations** for all nine official languages, in `Localization/`,
  using the game's own terms.
- **Optional for saves.** `optional_mod` is now true, so new saves made with the mod
  load without it and without a missing-mod prompt. Saves made with v14 or
  earlier record the mod as required. They load without a prompt while v15
  is installed, even if it is disabled.
- **Duplicate copies.** When both a Workshop copy and a local copy are installed,
  only the newest enabled copy runs; older copies define nothing.
- `saved_with_revision` is 413407 (game 1.2.1).

### Game 1.2.1 and DLC review

Read-only inspection of the 1.2.x sources (`ModTools/Src`) found no change to
what the mod uses in `GridConstructionController`: `Activate`,
`UpdateCursor`, `UpdateVisuals`, `CanCompletePassage`, `CanContinuePassage`,
the placed-point fields, the construction statuses it reads, and the
terrain/hex helpers. No DLC overrides the passage controller. Machine
Utopia's train tracks inherit the controller, and the mod acts only in
`passage_grid` mode. The 1.2.0 and 1.2.1 patch notes list no passage or
mod-API changes.

### Validation

- Lua 5.4.6: **23** lifecycle, **26** construction and **703** localization
  checks pass, and all **18** Lua files pass `luac -p`.
- **In game:** the Steam build 27381670 (game 1.2.1, Lua revision 413407) was
  run with Machine Utopia, Feeding the Future and Interplanetary Codex
  available. The run used smr-harness and `scenarios/flexible_passages.lua`.
  All **4** scenarios pass, with 64 assertions:
  - The patches install at startup, and every engine API the mod uses exists.
  - A passage is built through the native tool via an anchor off the straight
    line between two domes. It runs through the anchor and connects both domes.
  - **Options:**
    - The Mods heading is correct in all nine languages.
    - The list sorts A to Z with peer rows.
    - Info comes first, and its description renders in all nine languages.
    - Unticking the checkbox and applying restores the vanilla passage tool.
      Ticking it again reinstalls the patches.
  - Save metadata marks the mod optional, and `GetMissingMods` reports nothing.
- **Disabling the mod:** a colony with a bent passage was saved with v15,
  the game was restarted with no mods, and the save was loaded.
  - No missing-mod or load-anyway prompt appeared.
  - The passage was intact, ran through its anchor and connected both domes.
  - The passage tool was vanilla, and no mod globals remained.
- Harness logs from these sessions show no Lua errors from mod code. The only
  errors come from scenario drafts that were fixed during the run. Game logs
  are shared with other running games and were not deleted.

Not tested: Linux and macOS, and a full playthrough with colonists using the
passage. The vanilla right-click cancels the whole passage, start point
included, when only one group of points is placed. This is unchanged game
behavior.
## Earlier: Surviving Mars Relaunched 1.1.1.405907

### October 3 compatibility update

Metadata version **13**, runtime **1.0.5**, corrects the mod's inactive
starting-point checks. The current game's controller uses `false` before a
passage starts and after cancellation; checking only for `nil` caused an
extra active-passage preview refresh and could allow fixed-point release
while inactive. Both values now defer to native activation, and inactive
fixed-point release leaves anchors unchanged.

The installed game and a fresh debug session reported **1.1.1.405907**,
Lua revision **405907**. The
[official announcements](https://steamcommunity.com/app/3215050/allnews/)
list patch 1.1.1 on September 23 and a Linux-specific stability patch on
September 30. Windows compatibility targets the installed gameplay build.

Validation completed for this update:

- All **12** lifecycle and **26** construction regression checks pass.
- All **14** Lua files pass `luac -p` syntax checks.
- The existing in-engine lifecycle check passed on build 405907 before the
  v13 guard changes. The additional v13 native construction fixture has not
  completed a full run.
- The test fixture initially read a missing mod global through the engine's
  strict environment, causing an assertion. Its optional state lookup now
  uses `rawget`; loaded/unloaded strict-environment preflight checks pass.
- Read-only inspection of shipped `GridConstruction.lua` confirms the
  `false` starting-point state, current continuation/completion predicates,
  native undo groups and length limits. `UpdateVisuals` retains the game's
  Capital City edge-entry validation. `Construction.lua` confirms the
  current snapping/terrain helpers; `CommonLua/Modding/Mod.lua` confirms
  required/minimum mod Lua revision **350453**, which remains unchanged.
- The v13 payload was copied to `%AppData%/Surviving Mars Relaunched/Mods/flexible-passages`;
  all **16** deployed files and their relative file list were verified by SHA-256.

Changed runtime logic is confined to `Code/fp_construction_rules.lua`.
Version information, metadata, tests and this documentation were updated.
Existing `DEBUG_LOGS`, `DEBUG_CONSTRUCTION` and `DEBUG_VANILLA_CONSTRUCTION`
flags remain false by default. An inactive fixed-point release can now emit
its skip reason through the existing guarded logger. No assets, third-party
code or game-installation files were edited.

Game logs from the October 3 sessions beginning at 19:25:09, 19:33:49,
19:34:07 and 20:22:16 were reviewed, along with the isolated harness log
`daemon-20261004-000901.log`. The initial session loaded v12 from AppData.
The 20:22:16 log includes the test lookup assertion described above. No
logs were deleted. Completed passage construction, Capital City gameplay
placement and colony save/load still require the manual checks below.

### Migrated compatibility results

Metadata version **12**, runtime **1.0.4**, was checked on Windows on
September 26–27, 2026, in the original mod collection. Those historical
results are recorded in its
[compatibility report](https://github.com/facazevedo/surviving-mars-relaunched-mods/blob/fcc823d/COMPATIBILITY.md).

The update installs passage-controller wrappers after `ClassesBuilt` and
recreates runtime ownership state when classes are rebuilt. Unload restores
owned hooks; incomplete restoration is reported. Feature flags and existing
diagnostic flags retain their explicit boolean behavior.

The original checks covered independent and combined loading, enable/disable/
reapply, feature flags, restoration, and reload while enabled. They did not
exercise completed passage construction or colony save/load. No new in-game
validation is implied by this repository migration.

## Repository checks

Run `lua tests/compatibility_spec.lua` from the repository root for the
23 lifecycle, Options and duplicate-copy regression checks. They use simulated
engine boundaries. Run `lua tests/fp_construction_spec.lua` for 26 construction
behavior checks and `lua tests/fp_localization_spec.lua` for 703 localization
and metadata checks. `smr test --instance flexible-passages --project .` runs the
in-game scenarios.
Use `luac -p` on individual Lua files for syntax checks.

`tests/game_compatibility.lua` retains the original reversible in-game
lifecycle check for a disposable session with Flexible Passages loaded.

## Manual gameplay checks

1. Enable the mod and fully restart the game.
2. Complete a bent passage between domes and undo intermediate anchors.
3. Check vanilla sharp-bend, length, terrain, object, and reserved-space rules.
4. Save and reload, then disable/re-enable the mod and check for stale hooks.
5. Open Options > Mods > Flexible Passages, read Info, and toggle the option.
6. Disable the mod, restart, and load a save made with it.
7. Review fresh game logs for Lua errors and mod diagnostics.
