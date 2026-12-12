# Testing and known issues

These results cover Garden Space+ 1.0.0 on the [supported Windows build](technical.md#supported-build). We used disposable profiles and kept the normal garden resource budget in place. The counts below describe individual runs. They don't establish a maximum or guarantee the same performance on another PC.

## Large gardens and saves

| Test                    | Result                                                                                                                                                                                                                                  |
| ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Mixed garden            | Added 18 animals of each of six species to reach 115. A full restart and a separate in-memory reload both restored 115.                                                                                                                 |
| Animals and loose items | Added 30 seeds and 52 apples to a garden with 116 animals. The resulting 13,384,704-byte save contained 554,805 nodes. This used direct placement and skipped shop payment.                                                             |
| Paving stress test      | Restored 51 animals and 1,328 paving pieces from a 26,291,712-byte garden. The recovered file passed checks on all 786,557 nodes, the root and the payload.                                                                             |
| Existing saves          | Loaded standard ReTiP saves and a copy of a 52-animal save made with the original mod. A cutscene blocked the save request in that import test. Loading succeeded, but a subsequent write of that particular garden remains unverified. |
| Interrupted write       | Stopped a disposable session after it submitted a garden write. The file changed. A clean profile restored the backup and completed a new 26,215,424-byte write. An interruption can still damage a live save.                          |

Some stress tests used automation to select a copied save, create objects directly, request saves or shorten the autosave timer. Those runs test capacity and persistence. The hands-on checks below cover player interactions.

## Breeding

Each fresh comparison used the same eligible Whirlm pair and completed house. In the larger gardens, the extra animals were placed away from the entrance. The driver sent the game's command to direct one animal toward the other, steered the romance maze and acknowledged prompts. The game handled movement, house entry, scoring, delivery and hatching.

| Setup                           | Animals at the start of the test | Result                                                               |
| ------------------------------- | -------------------------------: | -------------------------------------------------------------------- |
| Unmodified ReTiP                |                                7 | Both parents entered and the stork delivered an egg.                 |
| Garden Space+                   |                                7 | Both parents entered and the stork delivered an egg.                 |
| Garden Space+                   |                               52 | One run produced a resident child. A repeat produced resident twins. |
| Original Unlimited Garden Space |                               52 | The new egg hatched and the child became a resident.                 |

The smaller runs ended before hatching. In the larger tests we matched each new egg to its parents and followed the children separately from an egg already in the garden. The game awarded Master Breeder in the larger population before the maze. The profile already had the regular Whirlm breeding award. First-time romance awards and trait inheritance still need independent checks.

An older saved courtship with 116 animals stalled on house entry. The same save reached successful entry on replay after changes to the automated input. Frame timing also differed. The original cause remains unclear. Garden Space+ leaves the house-entry logic unchanged.

## Everyday play and the interface

- A player selected an existing garden, bought and sold items, used Save and Quit, and opened Just for Fun. The log showed a helper arriving and the home count increasing after construction started. A fresh process loaded a copy of the saved regular garden, matching all 117,853 nodes, the root and the payload.
- Automated checks through the pause wheel completed both Save and Save and Quit and loaded another garden. A separate Just for Fun to regular switch worked with a direct front-end request. An earlier automated deferred request during play crashed during the transition. That crash remains unexplained and hasn't been reproduced through the ordinary save menu.
- The Player Journal and statistics panel were inspected at 1280×720 and 1600×900. At 720p the space chart showed 27 occupied squares alongside a 27.1% budget reading. The surface chart rendered at 900p. A physical Shift+F10 press enabled the panel with the game focused. The panel cleared on the open Journal and pause screens. The panel stops refreshing data from the previous garden during loading.
- Offline VivaAP checks succeeded with either mod loading first. Connected Archipelago progression and recovery of session and entitlement data remain unverified.

## Failure checks and remaining gaps

Startup checks blocked the enabled original mod in either load order. Disabling it in the Mods menu allowed startup, including with a saved setting left behind. Simulated build mismatches and required hook failures also stopped startup.

An invalid save structure was rejected before loading. A simulated failure to allocate output memory produced a save warning and left the garden file unchanged. A failed reader allocation stopped the session and the same input loaded on a clean launch. The build also passed 38 offline save-packing checks.

We still need to check manual seed placement, evolution, helper work and wages, near-full warnings, longer sessions, more display settings, other players' saves and actual disk failure. [Recovery instructions](recovery.md) cover backups and failed writes.

## Manual checklist

Use disposable profiles with separate backups. Keep the original mod disabled.

- [ ] Select a regular garden. Try Shift+F10, resize the window, open both Garden Space charts and check panel cleanup in menus.
- [ ] Buy and plant a seed, sell an item and check the balance. Complete a building. Check helper work, wages and an evolution where unlocked.
- [ ] Use Save, then Save and Quit. Switch to Just for Fun, return to the regular garden and restart. Check the original changes and counters.
- [ ] Above normal capacity, direct an eligible pair to each other. Confirm both enter the house, the stork delivers a new egg and the child becomes a resident. Note awards already held.
- [ ] Stop on a save warning. Record the build, garden type, last action, resolution and exact message. Keep saves and full logs private.

[Back to Garden Space+](../README.md)
