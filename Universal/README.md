# Universal saves for Amstrad Plus

**Recommended for new games targeting both PicoGX and M4 WiFi.** Include [DualSave.asm](DualSave.asm) once. Call `saveInit` at startup to detect the device and load progress. Call `saveWrite` when progress changes. Both devices use the same 16 KiB file.

[Choose a game ID](#choose-a-unique-game-id) | [Integrate the library](#add-it-to-a-new-game) | [Example source](universal.asm) | [Test cartridge](UNIVERSAL.cpr)

## Why use the SDK for PicoGX alone?

You do not need an M4 board or launcher. The SDK uses the same read, write and `STOP` commands described in the [official PicoGX programming guide](https://github.com/Neo2003/PicoGX/blob/master/Programming.md#saving-progress-high-score-or-anything-else). The guide explains how to transfer bytes. The SDK supplies a record format and handles decisions each game would otherwise need to implement.

- **Protect existing progress.** Two cartridges named RUNNER.cpr can share the same save path even in different folders. The SDK checks the game ID, format version, payload length and CRC-16. If a check fails, it disables writes so a later autosave cannot replace that record with defaults.
- **Handle the first launch separately.** A save counts as blank only if all 16 KiB are zero or all are `FF`. The game can set defaults in RAM and wait for a score or settings change before calling `saveWrite`. A partially written record with a blank first byte fails validation.
- **Return to ROM after a transfer.** PicoGX temporarily maps save data over bank zero during reads. After `STOP`, the SDK stays in RAM and checks for the original startup opcode and the cartridge's `M4SAVE` marker before returning. After writes, a settling interval precedes this check. If the mapping never returns, the wait can stall.

Before v2.1.1 the [367-byte example](universal.asm) passed four launches on physical PicoGX firmware 1.2.2, including two consecutive reloads after power cycles. This checks one implementation. The CRC can detect damage but cannot recover lost data or guarantee a write survives a power cut.

For a game with an established save layout, weigh the cost of migration against these benefits. The SDK requires a [specific RAM layout and interrupt handling](#memory-and-timing) and allows up to 16,374 bytes of game data. You can also apply these checks in your existing PicoGX routines.

## Choose a unique game ID

**Give each game its own four-character ID.** Use exactly four uppercase ASCII letters or digits (`A-Z`, `0-9`). Choose a distinctive combination, check your other projects and document it alongside the save layout. The SDK checks the characters but cannot tell whether another developer already uses the ID. Replace the sample IDs `UD01` and `RACE` before shipping.

The filename selects the file. The ID checks who owns the progress inside it. For example, `/Arcade/Runner.cpr` and `/Demos/Runner.cpr` can both select `/saves/Runner.SAV`. If the two games use different IDs, the launcher or SDK can reject the wrong record before it gets overwritten. If both reuse the same ID, version and size, a perfectly valid checksum can still belong to the wrong game. **Use distinct cartridge filenames as well as unique IDs.**

| Situation | What to do |
| --- | --- |
| Same game on M4 and PicoGX | Use the same ID, version, payload layout and cartridge basename. |
| Bug fix or compatible update | Keep the ID and save version unchanged so existing progress loads. |
| Same game, incompatible layout | Keep the ID and increment `saveVersion`. Plan a migration or use a separate filename. The SDK rejects older versions automatically. |
| Different game, or a demo with independent progress | Pick a new ID and a distinct filename. |
| Existing title with its own save format | Keep its current reader unless you have a tested migration. Adding the universal header changes the layout. |

**Before release**, try a disposable copy of another game's populated save under the new game's filename. The launcher should refuse it or `saveInit` should return `#FF` with writes disabled. Verify the file is unchanged. Only a genuinely blank save should receive first-run defaults.

## Try the example

Back up your saves. Use UNIVERSAL.cpr under its own name. On M4 launch with either [M4 Navigator](https://github.com/sosborne-godaddy/M4-Navigator) [v1.3.0](https://github.com/sosborne-godaddy/M4-Navigator/releases/tag/v1.3.0) or [M4RUN](https://github.com/sosborne-godaddy/M4RUN) [v1.1.0](https://github.com/sosborne-godaddy/M4RUN/releases/tag/v1.1.0) or later. The launcher prepares the file and provides the M4SAVE v2 handoff. Both cards use /saves/UNIVERSAL.SAV. Keep any earlier test files out of the way, including adjacent M4 saves.

1. Start fresh on PicoGX. White means the cartridge issued the first write.
2. Wait for SD activity to finish and power off. Copy the whole save to M4. Open the same CPR through either M4 launcher. Cyan means the first record passed validation and the cartridge issued the second write.
3. After SD activity stops, power off and copy the updated save back to PicoGX. Green means it restored the second record. Later launches stay green without writing.

You can also start on M4 and swap the devices in these steps. A solid colour is intentional. Blue means no supported interface was detected. Red means the SDK or example rejected the data or could not issue a write. A launcher may reject an unrelated or mis-sized file before the cartridge starts. Keep failed saves for diagnosis.

The example puts a counter at both ends of a 367-byte payload. Only the next launch verifies persistence. No conversion is needed.

## Add it to a new game

Build the working example with `rasm universal.asm -oc UNIVERSAL.cpr`. At the end of bank zero, after your game code, include the following declaration. Replace `RACE` with your ID. Leave `M4OK` unchanged.

```asm
saveRAM     equ #9000
saveSize    equ 64
saveVersion equ 1
    include "DualSave.asm"
    db "RACE","M4OK"
    assert $==#4000
```

The library emits the launcher marker, reads your ID from it and copies the ID into every new save. M4OK is the fixed marker suffix. The ID validates the record. It does not choose the filename. Keep cartridge basenames distinct on a shared card.

Start bank zero with DI or JP. Call saveInit once before clearing RAM. It installs the library, checks for a valid M4 handoff, otherwise probes PicoGX, then loads and validates the record. An invalid M4 token with the M4S2 signature disables writes. No second load call is required.

```asm
    di
    ld sp,#bff0
    ld bc,#7fa0
    out (c),c
    ld bc,#7f88
    out (c),c
    call saveInit
    cp 2
    jp z,restoreGame
    cp 1
    jp z,newGame
    jp playWithoutSaving
```

| A after saveInit | Meaning | Game action |
| --- | --- | --- |
| 0 | No device | Play with defaults and saving disabled |
| 1 | Blank file, all 00 or all FF | Populate the zeroed saveBuffer with defaults |
| 2 | Valid record | Check game-specific ranges before using saveBuffer |
| FF hex | Invalid ID, metadata, checksum or setup | Leave the file alone and offer defaults |

The byte at saveDevice is 0 for disabled, 1 for PicoGX and 2 for M4. If game-level validation fails, clear this byte to block later writes. Initialisation never commits a default record. The M4 launcher may already have created a blank file.

To save, update exactly saveSize bytes at saveBuffer and call saveWrite with the required mapping and interrupts disabled. Carry set means commands were issued. Carry clear means the SDK refused the write. Restore the game's normal mapping and interrupt state afterwards. Do not switch off immediately. Writes are not atomic and the hardware provides no final persistence acknowledgement here.

## Memory and timing

- Both calls clobber AF, BC, DE and HL. Keep lower cartridge bank zero at address 0, ASIC registers unmapped and interrupts disabled for each call. Use a stack in writable RAM outside the buffers and SDK. Call from a safe pause in the game, before raster effects or after suspending them. Large CRC and I/O operations can span many frames.
- Reserve #4000-#7FFF for initial load and leave #8000-#800B untouched until saveInit reads the handoff. The record stays at #4000. The payload starts at #4009 (saveBuffer). After loading you can reclaim memory above the payload through #7FFF. Keep the record mapped for each write.
- The example uses 654 RAM bytes at #9000-#928D without a callback. Reserve saveRAM through saveEnd minus one for the session. The exact size depends on the payload length. Check your assembler symbols. Keep the stack separate.
- PicoGX transfers and STOP recovery run in RAM. The code waits for the original startup opcode and the M4SAVE marker to return before resuming. A device that never restores the mapping can stall. This library targets standard CPRs up to 512 KiB, without extended cartridge block switching.

### PicoGX write timing in v2.1.1

Allow about 1 ms after WRITE and 240 ms after the write STOP on a standard Plus, in addition to data transfer and validation. The mapping check follows the delay. Reads use the original mapping check without these delays. See [RAM callback and timing](../PicoGX-timing.md) to keep audio or animation running during the post-write pause.

## File format

| Offset | Bytes | Meaning |
| --- | ---: | --- |
| 0 | 4 | ASCII game ID |
| 4 | 1 | Game save format version, 1 to 255 |
| 5 | 2 | Payload length, little endian |
| 7 | 2 | CRC-16/CCITT-FALSE, little endian |
| 9 | saveSize | Game data |

The checksum covers bytes 0-6 followed by the payload. It detects accidental corruption. The game must still check the meaning of its data. Choose saveSize from 1 to 16,374. The file remains 16,384 bytes. The last byte is reserved because the tested CPCSyntaxError PicoGX implementation can discard the final byte of a full-length write on STOP. The underlying M4SAVE v2 transport still supports the full file.

This header is for new integrations. Existing games may already use those bytes differently. Do not reuse their filenames or expect automatic migration. Keep older games on their existing format unless you design and test an explicit migration.

## Verification

CPCSyntaxError passed both device orders for the example, cross-device loads at the maximum payload, small and split records, refusal of invalid records and startup without a save device.

### Hardware results before v2.1.1

On physical hardware, the 367-byte example passed PicoGX (white) to M4 (cyan) and back to PicoGX (green) without conversion. The transferred 16 KiB file matched the expected second record byte for byte, including both counter bytes (02) and CRC-16 (0xCF8A). The maximum payload was tested in the emulator only.

On physical PicoGX firmware 1.2.2, the same 367-byte UNIVERSAL.cpr example passed four launches starting with no save. The first launch after flashing showed white. After a power cycle, cyan confirmed the first record and the cartridge issued the second write. Two further power cycles each produced green, confirming the second record loaded twice without another write. This test covers the RAM-based STOP recovery in the example.

## Run the optional emulator tests

Use Python 3, RASM on PATH and a CPCSyntaxError build with M4, PicoGX, scripted input and RAM dumps. The test expects a roms folder beside the emulator executable. From this directory, supply your own paths in this order.

```sh
python check_universal.py path/to/cpcse.exe path/to/M4-Navigator-v1.3.0.ROM path/to/M4RUN.ROM
```

The tests use temporary SD cards. They rebuild the example, exchange saves in both directions, check the payload limits and verify that malformed records remain unchanged. They also check the callback order for both libraries and confirm that read-only launches and M4 writes skip the callback. The emulator and launcher ROMs are separate downloads.
