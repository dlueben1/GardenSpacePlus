# Garden Space+

Garden Space+ lets you fit a lot more into your garden in *Viva Piñata: Trouble in Paradise* on ReTiP.

I made this as an alternative to the original Unlimited Garden Space mod. The original lets you keep adding things past the usual limit, but some larger gardens can run into trouble when you try to save. Garden Space+ also expands how much the game can save and load.

## What does it do?

- Fit more piñatas, plants, trees, decorations, buildings and other objects in one garden.
- Keep playing your existing gardens. Garden Space+ automatically backs them up when you open them.
- Play and breed piñatas as usual, even past the original space limit.
- Check Garden Space in the Player Journal or press **Shift+F10** for an optional statistics panel.

We saved a garden with **116 animals** and loaded another with **51 animals and 1,328 paving pieces**. We even got Whirlm twins in a garden with 52 animals. Those numbers are just [examples from testing](docs/testing.md). Your garden might fit more or less.

## Why isn't it unlimited?

*Trouble in Paradise* was built around the Xbox 360's hardware. Garden Space+ lifts many of those limits, but the game still has a resource budget. A tree, a paving slab and a piñata each use a different share of that budget, so there's no single limit for every garden.

The aim is to give you more room while keeping the game stable. Some rules still apply, including limits on crates and contracts. Busy gardens can slow down or take longer to save.

**The garden boundaries stay the same.**

## Installation

You'll need the 64-bit Windows build of ReTiP `0.10.0.24-dev.gbd833a2`. [Check your build](docs/technical.md#supported-build).

1. Close ReTiP and **back up your entire save folder**. It's usually in `Documents\retip`. Use a copy for testing.
2. Open ReTiP's Mods menu and **disable Unlimited Garden Space**. Garden Space+ replaces it. Disable any older **Unlimited Garden Space+** version too, then close ReTiP.
3. Extract `GardenSpacePlus.zip` into ReTiP's `mods` folder. You should have `mods\GardenSpacePlus\plugins\GardenSpacePlus.dll`.
4. Enable **Garden Space+** in the Mods menu and restart ReTiP. Before opening a garden, check the latest ReTiP log for `GSP ready` and `expand=1`. If either is missing, [check the installation](docs/technical.md#startup-checks).

## Garden statistics

Press **Shift+F10** in your garden to show or hide the panel. Under **F4 → TiP/Gameplay**, you can turn it on, change the shortcut or see how much of the budget you have left.

The percentage shows how much of the game's garden budget you're using. Visitors count too, so you might see the numbers change even when you haven't placed anything.

![Garden Space+ panel showing 27.1% of the garden budget in use and counts for animals, plants, buildings and other objects](docs/garden-statistics.png)

## Important save information

Version 0.2.0 is **experimental**. Testing is still underway.

Once you save a garden with Garden Space+, unmodified ReTiP may no longer be able to open it, even if you remove most of the piñatas and objects later. **Keep Garden Space+ installed and enabled for that garden.**

[How to restore a backup or safely remove Garden Space+](docs/recovery.md)

## Compatibility

Garden Space+ is for single-player. You don't need VivaAP. The two mods worked together in offline tests, whichever loaded first. Connected Archipelago play and progression still need testing.

## Credits

Thanks to Rare for *Trouble in Paradise*, the ReTiP and RexFabric developers for making this possible on PC, and SolarCookies for the original Unlimited Garden Space mod that inspired this project.
