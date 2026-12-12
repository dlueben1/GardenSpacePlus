# Unlimited Garden Space+

Independent single-player RexFabric replacement for UnlimitedGardenSpace on PC ReTiP. Preserve natural gameplay, player saves, awards, progression, genetics, residency and other mods' state. No Archipelago dependency, simultaneous old-mod operation, physical garden resizing or synthetic offspring. Treat this as a development build until reviewed with real gardens and a full breeding cycle.

## Local work

Read .research/index.md, memory-map.md and relevant topic notes before reverse engineering. Keep all other Markdown and research under ignored .research. Use retail default.xex addresses as authoritative, prototype symbols for interpretation. Record exact addresses, PPC contracts, installed dispatch, observations, negative results and open questions. Keep static inference separate from live validation. Never change game binaries, Ghidra instruction bytes or the original VivaAP workspace. Never commit private data, generated game code, SDK copies, credentials, dumps, saves or build outputs. No test source files.

Use PowerShell in this repository with CMake 3.24+, VS 2022 MSVC x64 and Windows SDK. Supply the pinned RexFabric API v1 header as .local/api.h or via REXFABRIC_HEADER. Its SHA256 is checked by tools/Build.ps1. The native DLL uses the static CRT. Python 3.10+ is only for offline inspection. The package contains the DLL, manifest, mod descriptor and Lua counters.

- `.\tools\Build.ps1` builds Release and creates dist/UnlimitedGardenSpacePlus.zip.
- `.\tools\Run.ps1 -Name demo -Drive -Expand -Items 1300 -Seconds 90` uses a new isolated runtime on first use. Repeat without -Items for a cold reload. Use -Animals 45 for the Whirlm workload. Use a new name for a clean copy. -WithAP uses an offline copy and appends _ap. -APFirst uses a separate _first_ap profile and loads VivaAP first. -BlockBackup simulates an unavailable backup location only on a new lab. -Fresh creates an empty profile on first launch. Leave out -Drive and use -Show to interact. Positive -Seconds terminates only that child at timeout. Allow time for I/O. Never use automated input against real saves.
- `.\tools\Diagnostics.ps1 -Name demo` extracts local runtime markers and hashes. `python tools/garden.py FIRST [SECOND]` inspects one save.txt or compares trees. Time, object ordering and events can change, so inspect differences individually.
- `.\tools\Deploy.ps1 -Game PATH` targets only mods/UnlimitedGardenSpacePlus on the pinned build. Disable the original mod in the loader first. Do not touch unrelated mods. Keep user installations untouched during development. Normal installs enable expansion. Isolated runs require -Expand. F4 setting ugsp_show_counts is optional.

The ignored .local/paths.json has game (install directory), archive (copy source containing B13EBABEBABEBABE), apFixture (optional local .aptip), research (read-only original topic tree), ghidra and ghidraHost (project files). Tools/lab.lua belongs only in the isolated runtime.

## Engine constraints

Host addresses and big-endian guest u32 pointers are distinct. Verify the pinned EXE, runtime and retail XEX before changing hooks. Chain call_next once. Honor guest allocation ownership and the async file queue. Finalize every native object and late module, restore temporary unit metadata and validate full tree reachability before publishing. Keep the native reader and extend its reference table. Never silently fall back to a truncated save. Preserve class-specific placement, helper controller and special item checks. Keep animal, egg and controller creation native.

A large garden can exceed the stock reader's mapping array. Never load it with the plugin removed or disabled. Keep a separate backup. Original and last-loaded recovery copies are below the selected user_data_root/UnlimitedGardenSpacePlus. See .research/development.md before restoring or releasing.