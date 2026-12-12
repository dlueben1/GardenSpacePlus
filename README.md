# Garden Space+

Garden Space+ expands garden capacity in **Viva Piñata: Trouble in Paradise** on Windows ReTiP. The game still decides who can move in, breed, hatch, work and earn awards. The physical garden boundary stays the same.

**0.2.0 is a development preview for controlled testing on disposable profiles.** A garden saved with Garden Space+ can outgrow the stock reader, even if the file looks small. **Keep the mod installed and enabled for expanded gardens.** Opening one with stock ReTiP or the original Unlimited Garden Space can crash the game or lose progress.

## Before you play

1. Close ReTiP. Copy the complete user-data folder to a separate location. By default it is `Documents\retip`. Check your `user_data_root` setting if you use a custom path. Preserve other mods' data too.
2. Use a test copy of your profile. In ReTiP's Mods menu, disable **Unlimited Garden Space** and any earlier **Unlimited Garden Space+**. Exit ReTiP. Those files can stay installed.
3. Extract `GardenSpacePlus.zip` into ReTiP's `mods` folder. Check for `mods\GardenSpacePlus\plugins\GardenSpacePlus.dll`. Avoid double nesting. Enable **Garden Space+** and restart.
4. Confirm the latest ReTiP log contains `GSP ready` and `expand=1` before selecting a garden. The native plugin is essential. If Windows or the loader skips the DLL, the plugin cannot warn you.

When the DLL detects a known conflict, a mismatched game build or an essential hook failure, it displays a Windows alert and closes ReTiP before garden selection. If you need to get back to the Mods menu, temporarily move the GardenSpacePlus folder outside mods. **Do not load a garden.** Fix the configuration, close the game and restore the folder. Keep original mod folder names for detection. The check follows the loader's disabled list and ignores saved CVar values.

## Supported build

Windows x64 ReTiP, RexFabric ABI 1, runtime `0.10.0.24-dev.gbd833a2`, build stamp `20261031_0309`. Only this exact combination has been tested. Use `Get-FileHash` in PowerShell to check local files.

| File | SHA-256 |
| --- | --- |
| retip.exe | `7f9ba911ba83b592f7aaac6ca173c595543162b9dc97c6686374e94472e5741d` |
| rexruntimerd.dll | `bb60cc6b9bf8d74ee8fcaca2317c9fba6173ce60da9df5ce06bb64dd58feed0a` |
| assets/default.xex | `e93e59cb22cc65b6acd0487130cadc91e8158b15c97747915b9167b9322a332a` |

## What changes

The mod lifts the technical count ceilings for 22 classes, including animals, eggs, trees, plants, helpers, homes and paving. It raises the weight ceiling and removes the old estimated serialization charge. It retains native object creation, serialization and the save queue. As the garden grows, the mod packs linked memory blocks and grows the reader's reference table as needed.

The game still models a 512 MiB resource pool. It reserves space for other systems and charges for individual objects and new kinds of objects. The gauge measures the share of the currently available garden budget. It can move even when the animal count stays the same. It does not measure Windows RAM or predict file size.

Expect restrictions on placement, helper roles and hiring, contracts (5), crates (4), special objects and gameplay prerequisites. Physical space, engine allocations and simulation speed still matter. More objects can cause loading pauses, slow saves or instability. Allow saving to finish before closing the game.

## Statistics

Use **F4 → TiP/Gameplay** to enable `gsp_show_counts` or press **Shift+F10** while the game has focus. Change `gsp_toggle_key` to a different key name such as `F8`, or clear it to disable the shortcut. Shift stays required. `gsp_details` adds modeled charged and free MiB.

Animals include budgeted visitors and off-screen animals. Total objects also includes classes omitted from the panel. The last save size refers to the last successful garden write observed since loading, including the file wrapper. Unsaved changes and memory-only snapshots have no displayed file size. The native Journal remains available. Its chart rounds and groups contributions, so small categories can disappear.

## Migration, recovery and removal

Use a duplicate of an existing garden. A successful save writes the expanded layout in the usual slot. There is no separate conversion step. Stock-format archives and a 52-animal save generated with the original mod loaded successfully. The game blocked saving the imported garden during a cutscene. Third-party archives still need verification.

Before loading a nonempty supported file, Garden Space+ checks its structure and copies the garden, profile and headers under `user_data_root\GardenSpacePlus\original` and `last-loaded`. Each holds a `by-slot\<garden>` directory with its own copy of the shared profile. Earlier flat backups stay in place. The first copy is retained. The second refreshes on import, not after each save. If backup fails, garden file publication is blocked. Check free space, permissions and the log for `backup_failed` or `save_rejected`. Profile changes can still occur. New blank gardens have no previous file to preserve. Older preview backups may remain in `UnlimitedGardenSpacePlus`.

1. Close ReTiP and preserve the current data separately. Prefer restoring your complete known-good pre-installation backup into a clean profile copy.
2. For a slot recovery, open the appropriate `by-slot\<garden>` directory. Choose a matching `pinsav…` folder, `pinpro` and their `.header` files from the same snapshot. Copy the two folders to `B13EBABEBABEBABE\4D53085F\00000001` under the duplicate user-data root. Copy the headers to `B13EBABEBABEBABE\4D53085F\Headers\00000001`. Keep the same slot names.
3. Verify the garden and progression on the duplicate. A shared profile may reflect a different slot or point in time. The automatic copies are per file and exclude external mod state. Never use a partial backup or assume that "original" was created before expansion.
4. Before uninstalling, archive all expanded saves outside the active profile and restore verified pre-expansion saves. Then disable Garden Space+ and remove its directory. Reducing the population does not guarantee stock compatibility.

The source checkout also includes `tools\Recover.ps1 -Snapshot PATH -Slot NAME -Destination NEW_FOLDER`. Point it at `original` or `last-loaded`. It verifies copies and refuses to overwrite an existing directory.

VivaAP is optional. Offline tests have run in both plugin orders. Keep its entitlement and session files with your full profile backup. Connected progression and entitlement recovery remain unverified.

## Validation and limits

Isolated native automation loaded a six-species addition to reach 115 charged animals, reloaded the mixed garden, and restored 115 animals through the retained snapshot path. A stress run restored 51 animals and 1,328 paving pieces from a 26,291,712-byte garden. After interrupting a write in a disposable copy, a clean profile restored the backup and saved again. These are observed workloads, not guaranteed limits.

### Breeding is still under test

Two eligible Whirlms completed fresh courtships in stock ReTiP and Garden Space+ at seven charged animals, and in Garden Space+ and the original mod at 52. All four trials reached house entry and stork delivery. Above capacity, Garden Space+ produced a single resident child in one run and twins in another. Master Breeder was awarded before the maze in the larger population. The profile already held the regular breeding award. First-time romance awards and trait inheritance still need independent checks.

The lab sent the game's direct-to-animal command, steered the maze and acknowledged prompts. It used the existing house and parents. A previously stalled 116-animal courtship completed entry on replay. The earlier freeze remains unexplained. No house-entry logic was patched.

### Other test limits

A 116-animal test added 30 seeds and 52 apples, then saved. Some stress runs directly populate objects, request saves or accelerate timers. A prior lab call that requested a deferred front-end change during gameplay crashed. Save and Quit through the actual pause wheel completed and opened another garden in both automated and hands-on checks. A cold reload of the hands-on regular garden matched the saved tree. The old direct-call crash remains unexplained.

The player session exercised buying, selling, helper dispatch and construction. The panel and Journal were checked at 720p and 900p. Manual seed placement, evolution, helper work and wages, near-full warnings, more display settings, long sessions and physical disk failure still need checks. Single-player only.

## Controlled testing checklist

Use disposable profiles with separate backups. Keep the original mod disabled.

- Select a regular garden. Try Shift+F10, resize the window, open both Garden Space charts and check panel cleanup in menus.
- Buy and plant a seed, sell an item and check the balance. Complete a building. Check helper work, wages and an evolution where unlocked.
- Use Save, then Save and Quit. Switch to Just for Fun, return to the regular garden and restart. Check the original changes and counters.
- Above normal capacity, direct an eligible pair to each other. Confirm both enter the house, the stork delivers a new egg and the child becomes a resident. Note awards already held.
- Stop on a save warning. Record the build, garden type, last action, resolution and exact message. Keep saves and full logs private.

## Build from source

Use Windows, CMake 3.24+, Visual Studio 2022 with MSVC x64 and a recent Windows SDK including C++/WinRT. Run `.\tools\Build.ps1` from PowerShell. It obtains the [pinned RexFabric v1 header](https://github.com/SolarCookies/RexFabric/blob/5389cd5b9e0c7f6efe56912db3b57faa271b94dc/include/rexfabric/api.h) if missing and verifies its SHA-256. For offline builds supply that file via `-Header PATH`. Release compilation, CTest and packaging produce `dist\GardenSpacePlus.zip`. No game files or VivaAP checkout are required to build.
