# Backups and save recovery

**Close ReTiP before copying or restoring files.** Keep a separate copy of your entire current save folder, even if you think a save is damaged. Work on a duplicate so you can try another recovery point if needed.

## Where to find your saves

ReTiP normally stores your data in `Documents\retip`. If you've set `user_data_root`, use that folder instead. In this guide, `<root>` means the folder you actually use.

Before installing Garden Space+, copy the entire folder somewhere safe. Include other mods' data, especially VivaAP session and entitlement files. The automatic backups cover the garden and its shared game profile only.

## Choosing a backup

The safest option is a complete, known-good backup from before you installed the mod. Restore a copy of it to a separate folder and point ReTiP at that copy before testing. Keep the original backup untouched.

If you need to recover one garden, look under `<root>\GardenSpacePlus`. Garden Space+ checks an existing save as it loads and keeps two copies for each slot.

| Folder | What it contains |
| --- | --- |
| `original\by-slot\<garden>` | The first copy made for that slot. It may already be an expanded save. |
| `last-loaded\by-slot\<garden>` | The copy taken at the most recent load. Saving during play doesn't refresh it. |

A brand-new garden has no previous file to copy. Older previews may have left files directly under `original` or `last-loaded`, or used a folder called `UnlimitedGardenSpacePlus`. Check the contents and dates before choosing a copy.

## Restoring one garden

A garden folder starts with `pinsav`. Use its full name in place of `<garden>` below. Each backup includes the shared profile as it existed when that garden was loaded. Restoring it can roll back progress shared with your other gardens.

1. Choose one complete backup. Open its `by-slot\<garden>` folder and find the `<garden>` and `pinpro` folders, plus `<garden>.header` and `pinpro.header`. Check that the folders contain `save.txt` and `profile.txt` respectively. Keep any thumbnails.
2. In a new recovery folder, create the two paths below. Copy everything from the **same backup**, keeping the names unchanged.

   | Copy | Destination inside the new recovery folder |
   | --- | --- |
   | Both folders, including their contents | `B13EBABEBABEBABE\4D53085F\00000001` |
   | Both `.header` files | `B13EBABEBABEBABE\4D53085F\Headers\00000001` |

3. Point ReTiP's `user_data_root` at the new recovery folder. Remember your previous setting. Keep Garden Space+ enabled if the garden may have been saved with it. [Check that it loaded](technical.md#startup-checks) before selecting the garden.
4. Check your garden, profile progress and any other mod data you rely on. Close ReTiP before switching back to your usual folder. Keep the old files until you've verified the recovery.

The automatic backup copies files individually. If a file is missing or incomplete, use another complete backup. Don't mix files from different dates or slots.

### Optional PowerShell recovery

The [source repository](https://github.com/dlueben1/GardenSpacePlus) includes `tools\Recover.ps1`. From the repository root, replace the three placeholders in this command.

```powershell
.\tools\Recover.ps1 -Snapshot "PATH" -Slot "NAME" -Destination "NEW_FOLDER"
```

Use the path to `original` or `last-loaded` for `PATH`, the full `pinsav…` folder name for `NAME` and a folder that doesn't exist yet for `NEW_FOLDER`. The script stages the files in the layout above, checks their hashes and refuses to overwrite an existing destination. It doesn't change ReTiP's settings. Continue with step 3.

## If a backup or save fails

Stop trying to save. If the mod can't complete the backup, it blocks the garden write. The shared profile can still change. Preserve the files, check free disk space and folder permissions, and look for `backup_failed` or `save_rejected` in the latest ReTiP log. An interrupted write can leave a damaged file even when a backup is available.

## Removing Garden Space+

A successful save writes the expanded format into the usual slot. Reducing the population later doesn't convert the save back. Loading an expanded garden with unmodified ReTiP or the original Unlimited Garden Space mod can crash the game or lose progress.

Before disabling Garden Space+, close ReTiP, archive all expanded gardens outside the active profile and restore verified pre-expansion saves. If you have no compatible copy of a garden, keep Garden Space+ enabled to play it. Once only compatible saves are in use, you can disable the mod, close ReTiP and remove `mods\GardenSpacePlus`.

[Back to Garden Space+](../README.md)
