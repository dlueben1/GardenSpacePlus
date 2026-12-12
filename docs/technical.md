# Technical details

## Supported build

Garden Space+ 0.2.0 targets Windows x64 ReTiP, RexFabric ABI 1, runtime `0.10.0.24-dev.gbd833a2`, build stamp `20261031_0309`. This is the only tested combination.

To check your files, open PowerShell in the folder that contains `retip.exe` and run this command.

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath .\retip.exe, .\rexruntimerd.dll, .\assets\default.xex
```

Compare the results with the table. Uppercase and lowercase letters are equivalent. If any value differs, don't open an expanded garden on that installation.

| File | SHA-256 |
| --- | --- |
| retip.exe | `7f9ba911ba83b592f7aaac6ca173c595543162b9dc97c6686374e94472e5741d` |
| rexruntimerd.dll | `bb60cc6b9bf8d74ee8fcaca2317c9fba6173ce60da9df5ce06bb64dd58feed0a` |
| assets/default.xex | `e93e59cb22cc65b6acd0487130cadc91e8158b15c97747915b9167b9322a332a` |

## Startup checks

After enabling Garden Space+ and restarting ReTiP, find `GSP ready` and `expand=1` in the same line of the latest ReTiP log. If the line is missing, check that the ZIP was extracted only once and the DLL is at `mods\GardenSpacePlus\plugins\GardenSpacePlus.dll`. A blocked or missing DLL cannot display its own warning. The optional Lua panel can load separately.

Garden Space+ checks the enabled mod folders against the disabled list in `mods\mods.json`. Leave folder names unchanged. Disable `UnlimitedGardenSpace` and `UnlimitedGardenSpacePlus` in the Mods menu. Turning off the original mod's F4 option alone leaves it enabled in the loader. A stored setting by itself won't trigger a conflict.

A known conflict, unsupported build, configuration error or failed required hook stops startup with a Windows alert. To reach the Mods menu, close ReTiP and move `GardenSpacePlus` outside `mods` temporarily. Fix the conflict without opening any garden. Close ReTiP, put the folder back, restart and check the log again.

## Capacity and saves

The mod raises count limits for 22 object classes, including animals, eggs, trees, plants, helpers, homes and paving. It raises the weight ceiling and removes the estimated cost of the old save format from the garden budget. The game still creates objects, applies gameplay rules, serializes the garden and queues the file write. The mod packs the serialized data from linked memory blocks and expands the reader's reference table as needed.

The engine models a 512 MiB resource pool, reserving part of it for other systems. It charges for individual objects and for introducing new kinds of objects. The available garden budget can therefore change independently of the animal count. Physical room, memory allocation and simulation speed can all become bottlenecks. Placement rules, helper roles and hiring, contracts (5), crates (4), special items and gameplay requirements still apply.

Large gardens can cause pauses, slow saves or instability. Let the write finish before closing ReTiP. See [save recovery](recovery.md) before changing builds or removing the mod.

## Panel settings

Open **F4 → TiP/Gameplay**.

| Setting | Default | Effect |
| --- | --- | --- |
| `gsp_show_counts` | Off | Shows or hides the panel. |
| `gsp_toggle_key` | `F10` | Hold Shift and press the selected key while the game has focus. Set `F8` for Shift+F8 or clear the field to disable the shortcut. |
| `gsp_details` | Off | Adds the estimated used and free garden budget in MiB. |

The percentage is the share of the currently available garden budget in use. It doesn't measure Windows RAM or predict save size. Animals include visitors and off-screen animals. The total includes objects without a separate row. The Player Journal groups and rounds contributions into squares, so small categories can disappear.

**Last save** shows the size of the last successful garden write observed since loading, including the file wrapper. Unsaved changes and memory-only snapshots don't update that value.

## Build from source

Use Windows, CMake 3.24 or newer, Visual Studio 2022 with MSVC x64, and a recent Windows SDK including C++/WinRT. The build uses the static C++ runtime. You don't need game files or a VivaAP checkout.

From the root of the [source repository](https://github.com/dlueben1/GardenSpacePlus), run the build in PowerShell.

```powershell
.\tools\Build.ps1
```

The script builds Release, runs CTest and packages the files in `dist\GardenSpacePlus.zip`. It downloads the [pinned RexFabric v1 header](https://github.com/SolarCookies/RexFabric/blob/5389cd5b9e0c7f6efe56912db3b57faa271b94dc/include/rexfabric/api.h) if needed. For an offline build, pass `-Header PATH` or set `REXFABRIC_HEADER` to the header's path. The script verifies the header's SHA-256 in every case.

[Testing and known issues](testing.md) · [Back to Garden Space+](../README.md)
