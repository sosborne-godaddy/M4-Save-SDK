# M4 Save SDK v2.1.1

Add high scores, settings and game progress to an Amstrad Plus cartridge. The **Universal Save SDK** lets one game use the same 16 KiB save on PicoGX and M4 WiFi. It also works on PicoGX alone.

**[Download the complete SDK](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/download/v2.1.1/M4-Save-SDK-v2.1.1.zip)** | [Universal test cartridge](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/download/v2.1.1/UNIVERSAL.cpr) | [Release notes](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/tag/v2.1.1) | [Checksums](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/download/v2.1.1/SHA256SUMS.txt)

## PicoGX write timing in v2.1.1

Rebuild games using either the Universal or v1 library to pick up the new PicoGX write delays. Existing save layouts and M4 launcher requirements are unchanged. See the [release notes](RELEASE.md) and [optional RAM callback](PicoGX-timing.md).

## What developers and players need

- **In your game**, include [DualSave.asm](Universal/DualSave.asm) once. The library detects the device, validates the save and handles reads and writes. The examples use RASM.
- **On PicoGX**, launch the CPR directly. No M4 hardware or launcher is required. [Why use the SDK for PicoGX alone?](Universal/README.md#why-use-the-sdk-for-picogx-alone)
- **On M4 WiFi**, the player installs one of the launchers below alongside the M4 ROM. The launcher opens the save and passes the data and file handle to the cartridge at startup. Launch through either one each time you want to save.

| M4 launcher | Minimum version for the universal library | How to launch from BASIC |
| --- | --- | --- |
| [M4 Navigator](https://github.com/sosborne-godaddy/M4-Navigator) | [v1.3.0](https://github.com/sosborne-godaddy/M4-Navigator/releases/tag/v1.3.0) | Type `\|NAV` and select the CPR in the file browser. |
| [M4RUN](https://github.com/sosborne-godaddy/M4RUN) | [v1.1.0](https://github.com/sosborne-godaddy/M4RUN/releases/tag/v1.1.0) | Type `\|M4RUN` for the cartridge picker or `\|M4RUN,"GAME.CPR"` to launch directly. |

## New games

1. Read the [integration guide](Universal/README.md#add-it-to-a-new-game) and check the [RAM and interrupt requirements](Universal/README.md#memory-and-timing). The library supports 1 to 16,374 bytes of game data.
2. [Choose a unique four-character game ID](Universal/README.md#choose-a-unique-game-id) using uppercase letters and digits. Set the payload size and save format version. Keep the ID the same on both devices.
3. Call `saveInit` once at startup, before clearing RAM. It loads the record and reports whether it is valid, blank, incompatible or unavailable. Only initialise a new record on a blank save. Allow play without saving if the device is unavailable or the record fails validation.
4. When progress changes, update `saveBuffer` and call `saveWrite` at a safe point. The library maintains the header and CRC-16. Verify that the game restores progress after a power cycle.

The [working example](Universal/universal.asm) shows the complete startup sequence and both calls. The library uses the M4SAVE v2 protocol on M4 and the [PicoGX save commands](https://github.com/Neo2003/PicoGX/blob/master/Programming.md) on PicoGX.

## Adding M4 save support to an existing PicoGX game

**Check the existing save layout first.** A 16 KiB file can contain many different record formats. Back up a populated save before changing the game.

| Existing game | Recommended approach |
| --- | --- |
| Already uses M4SAVE v1 | Keep the [v1 library and record layout](V1.md). Rebuild with the updated dual.asm to use the PicoGX timing changes. |
| Has a custom PicoGX format with a stable four-byte ID at the start | Keep your PicoGX routines and use the [low-level M4SAVE v2 guide](V2/README.md) to read and write the same layout on M4. |
| Can adopt the [universal nine-byte header](Universal/README.md#file-format) | Use the universal library for both devices. Plan a migration for existing saves if their layout differs. |
| Has no four-byte ID or uses those bytes for something else | Design a compatible record and conversion path before enabling M4 writes. Keep the original files safe during migration. |

Adding the cartridge marker alone does not implement saving. The game must load the record and write updated progress. Renaming a file cannot convert its contents.

## Save files and transfers

For `/Games/Runner.cpr`, both devices normally use **`/saves/Runner.SAV`** at the root of the SD card. Both M4 launchers check there first, then look beside the CPR for an older save if the shared file is absent.

**The filename selects the file. The ID identifies the game.** Two cartridges named `Runner.cpr` in different folders can share one save path. Give unrelated games distinct filenames and IDs. A valid checksum alone cannot tell you which game created the file.

To move progress, wait for card activity to finish and power off. Back up the destination, then copy the complete save to the other card's root `/saves/` folder. Match the destination CPR's base name. Games using the same record layout on both devices need no conversion. There is no automatic synchronisation.

## Which example should I run?

| Cartridge | Purpose | Expected result on successive cold launches |
| --- | --- | --- |
| [UNIVERSAL.cpr](Universal/UNIVERSAL.cpr) | Recommended first test on PicoGX, M4 or both | White, cyan, then green. Later launches stay green. |
| [FULLTEST.cpr](V2/FULLTEST.cpr) | Low-level M4SAVE v2 test on M4 only | White, cyan, then green after checking both full-file patterns. |
| [counter.cpr](counter.cpr) | Original [v1 counter](V1.md#try-the-counter-first) on either device | White, then green. The counter increments on each launch. |

Start with a fresh test filename or back up and move any previous test save first. See the [universal test instructions](Universal/README.md#try-the-example) for the transfer sequence and error colours.

Before v2.1.1, the 367-byte universal example passed a physical PicoGX to M4 to PicoGX round trip without conversion. It also passed four launches on PicoGX firmware 1.2.2. The maximum payload was tested in CPCSyntaxError only. [Test details](Universal/README.md#verification)
