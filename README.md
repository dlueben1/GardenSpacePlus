# Garden Space+

Garden Space+ lets you fit a lot more into your garden in _Viva Piñata: Trouble in Paradise_ on ReTiP.

I made this as an alternative to the original Unlimited Garden Space mod, because that doesn't always work right. The original lets you keep adding things past the usual limit, but some larger gardens can still run into trouble when you try to save. Garden Space+ also expands how much the game can save and load by changing the save file format.

## What does it do?

- Fit more piñatas, plants, trees, decorations, buildings and other objects in one garden, without the same save file and breeding limitations that the Unlimited Garden Space mod has.
- Keep playing your existing gardens, they get converted to the Space+ file format upon save.
  - Garden Space+ automatically backs them up when you open them.
- Lets you check Garden Space in the Player Journal or press **Shift+F10** for an optional statistics panel.
- Save files are only as big as they need to be - some smaller gardens actually have smaller file sizes than before!

## Why isn't it unlimited?

_Trouble in Paradise_ was built around the Xbox 360's hardware, and the limits aren't as simple as changing a few numbers around. Garden Space+ lifts many of those limits, but the game still has certain fixed resource budgets. A tree, a paving slab and a piñata each use a different share of that budget, so there's no single limit for every garden.

The aim is to give you more room while keeping the game stable and breaking as few things as possible. Some rules still apply, including limits on crates and contracts. Busy gardens can slow down or take longer to save.

This isn't my primary project and the goal was to get a working version of the Unlimited Garden Space mod, not to create gigantic universes. It's a big bump up but moving the limit any higher would be a bigger project.

**The garden boundaries stay the same.**

## Installation

You'll need the 64-bit Windows build of ReTiP `1.15`

1. Close ReTiP and **back up your entire save folder** to be safe. It's usually in `Documents\retip`. Use a copy for testing.
2. Open ReTiP's Mods menu and **disable Unlimited Garden Space**. Garden Space+ replaces it. Then close ReTiP.
3. Extract `GardenSpacePlus.zip` into ReTiP's `mods` folder. You should have `mods\GardenSpacePlus`.
4. Enable **Garden Space+** in the Mods menu and restart ReTiP.

> [!NOTE]
> If you encounter issues, [check the installation guide](docs/technical.md#startup-checks).

## Garden statistics

Press **Shift+F10** in your garden to show or hide the panel. Under **F4 → TiP/Gameplay**, you can turn it on, change the shortcut or see how much of the budget you have left.

The percentage shows how much of the game's garden budget you're using. Visitors count too, so you might see the numbers change even when you haven't placed anything.

![Garden Space+ panel showing 27.1% of the garden budget in use and counts for animals, plants, buildings and other objects](docs/garden-statistics.png)

## Important save information

Once you save a garden with Garden Space+, unmodified ReTiP will no longer be able to open it, even if you remove most of the piñatas and objects later. **Keep Garden Space+ installed and enabled for that garden.**

[How to restore a backup or safely remove Garden Space+](docs/recovery.md)

## Compatibility

Garden Space+ is intended for single-player, no clue what it'll do to multiplayer.

It's 100% compatible with the TiP Archipelago mod.

## AI Disclosure

This was primarily made by Local LLMs and Codex, because it's not my main project (TiP Archipelago is). It's based on my understanding of the game's limits and code, for what that's worth.

If that's not something you're comfortable with, continue to use the Unlimited Garden Space Mod instead. It's included in ReTiP.

## Credits

Thanks to Rare for _Trouble in Paradise_, the RexFabric developers for making this possible on PC, and SolarCookies for ReTiP and the original Unlimited Garden Space mod that inspired this project.
