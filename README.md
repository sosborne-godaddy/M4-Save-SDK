# M4 Save SDK v2.1.0

**[Download the complete SDK](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/download/v2.1.0/M4-Save-SDK-v2.1.0.zip)** | [Universal test cartridge](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/download/v2.1.0/UNIVERSAL.cpr) | [Release notes](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/tag/v2.1.0) | [Checksums](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/download/v2.1.0/SHA256SUMS.txt)

## Universal Save SDK for new games

**Start with the [Universal Save SDK](Universal/README.md)** for a new game on both M4 WiFi and PicoGX. One RASM include handles device detection, loading, validation and writing. Use M4 Navigator v1.3.0 or M4RUN v1.1.0 or later on M4. The same save transfers between devices without conversion.

**Developing for PicoGX alone?** You can use the library without an M4. It checks whether a save belongs to your game, detects damaged records and waits for the cartridge ROM to return after `STOP`. [See what the SDK adds to the PicoGX protocol](Universal/README.md#why-use-the-sdk-for-picogx-alone).

**[Choose a unique four-character game ID](Universal/README.md#choose-a-unique-game-id)** before releasing your game. The filename selects a save, and the ID helps prevent a different game from overwriting it. Keep the ID stable across both devices and compatible releases. The SDK also checks the format version, payload length and CRC-16.

| Your project | Start here |
| --- | --- |
| New game with 1 to 16,374 bytes of game data | [Universal guide](Universal/README.md) and [working example](Universal/universal.asm) |
| Existing game using M4SAVE v1 | Keep the v1 interface documented below. No rebuild is needed. |
| Game with its own 16 KiB layout and PicoGX routines | Use the [M4SAVE v2 integration guide](V2/README.md) for the M4 side. |

The universal library uses the existing M4SAVE v2 launcher protocol. Its nine-byte save header is a separate file format. Existing games do not automatically migrate.

## M4SAVE v1 dual-save SDK

Use one CPR and one save format on both devices. This guide covers the **M4SAVE v1** interface for Amstrad Plus cartridge games. The example and library use RASM.

**Confirmed on real hardware.** A save transferred from M4 WiFi to PicoGX and back retained progress without conversion. Both paths must use the same game ID and record layout inside the 16 KiB file.

If your game already uses this interface, **the move to `/saves/` requires no game changes or rebuild**. Navigator chooses the file and passes an open handle to the cartridge. PicoGX manages its own file. The game never needs an SD path.

| File | Purpose |
| --- | --- |
| [counter.asm](counter.asm) | Complete cartridge with RAM setup, validation and a save on every cold launch |
| [counter.cpr](counter.cpr) | Ready-to-run example |
| [marker.asm](marker.asm) | Bank zero declaration and size checks |
| [dual.asm](dual.asm) | Device detection, record buffer and write routines |
| [Programming.md](https://github.com/Neo2003/PicoGX/blob/master/Programming.md) | PicoGX protocol reference |

## Try the counter first

| First launch on a blank save | Next launch after a successful write |
| --- | --- |
| ![White counter screen](screenshots/first.png) | ![Green counter screen](screenshots/second.png) |

These CPCSyntaxError captures show the same cartridge launched twice with M4RUN. White means the record was blank. Green means the previous record passed validation. The example uses colours so you can test saving without building a game around it.

Use a disposable card or a **unique cartridge filename**. A fresh games folder alone does not isolate a test because both devices look in the root `/saves/` folder. Back up existing saves before testing.

Use the supplied CPR or run this in the SDK directory with RASM on your path.

```sh
rasm counter.asm -oc counter.cpr
```

1. **M4** — Install M4 Navigator v1.3.0 alongside the M4 ROM. Use a Plus with M4 cartridge support and enough flash for a 512 KiB cartridge. The reference setup uses M4 ROM 2.0.8 in slot 6 and Navigator in slot 5. Copy just `counter.cpr` to a writable card. From BASIC, run `|NAV` and open the cartridge. Launch through Navigator each time so it can prepare the save. Alternatively, install M4RUN and launch the cartridge with `|M4RUN`. No separate helper ROM or BASIC loader is needed.
2. **PicoGX** — Launch the same CPR from PicoGX with save-capable firmware. The PicoGX reference documents saves from firmware 1.0.5 onwards.
3. Wait for card activity to finish before powering down. Power-cycle and relaunch. The screen shows what the cartridge **read at startup**. A later cold launch confirms whether the write persisted.

| Screen | Meaning |
| --- | --- |
| White | Blank record. The counter attempts to save 1. |
| Green | Valid previous record. The counter increments and attempts to save again. |
| Blue | No usable save device. No write is attempted. |
| Red | The counter rejected the record. No write is attempted. |

Navigator can reject a wrong-sized file or foreign game ID before the counter runs. The counter itself uses `CNT1` at offsets 0–3, the count at offset 4 and its bitwise complement at offset 127. The count wraps after 255.

## File location and transfer

For `/Games/counter.cpr`, both devices use **`/saves/counter.SAV` at the SD card root**. The file is 16 KiB (16,384 bytes). Its name follows the CPR filename, independently of the four-byte game ID.

Navigator checks the shared path first. If there is no shared match, it will keep using an existing `/Games/counter.SAV` beside the CPR. If neither exists, Navigator creates the root folder as needed and a zero-filled save on first launch of a recognised cartridge. It does not create saves while browsing. If the shared file fails validation, Navigator stops the launch and leaves any local copy alone.

To transfer progress in either direction, power off after saving, back up the destination and copy the **entire SAV** into the destination card's root `/saves/` folder. When exporting an older M4 save, check which copy Navigator actually uses. Keep the same CPR filename and compatible game record on both devices. There is no automatic synchronisation. Two CPRs with identical filenames in different folders share one central save.

## Adding Navigator to an existing PicoGX game

Start with the on-disk layout. An existing PicoGX save is reusable without conversion if it already satisfies these rules.

- The first **16–128 bytes** contain the entire record the SDK needs to read and update. Choose one fixed length `N` in that range. The rest of the 16 KiB file is outside this interface.
- The first four bytes of a populated record match a stable four-character ASCII game ID. The ID is part of `N`. Keep any existing version, bounds and integrity checks.
- A record of `N` zero bytes or `N` bytes of `#FF` means blank. Your game must initialise it safely.

If your game uses a different header, stores essential data beyond byte 127 or needs more than 128 bytes, plan a compatible layout or migration before enabling writes. Adding the marker alone cannot convert existing progress. Keep backups and use a distinct filename for incompatible formats. A new game ID by itself does not select a different file.

Replace the game's direct PicoGX read and write calls with the SDK calls below. Keep the game's existing serialisation and validation where compatible. Do not run both write paths. Navigator recognises the declaration without a per-game launcher update.

## Integrating a game with RASM

### 1. Declare the record in bank zero

Reserve the final 16 bytes of bank zero. Assemble the bank at address zero and put it first in the CPR as a full 16 KiB `cb00` chunk. After the rest of the bank zero code and data, add the following, replacing `GAME` and `32` with your ID and record length.

```asm
saveLength equ 32
    include "marker.asm"
    db "GAME","M4OK"
    assert $ == #4000
```

The include pads the bank up to `#3FF0` and defines `saveGameID` immediately before the four ID bytes you supply. Check the **final packaged CPR** after any packing or title-screen build steps. Navigator expects the marker at file offset `#4004` and does not search reordered chunks.

### 2. Run the save module from writable RAM

Include `dual.asm` at its RAM execution address and copy the entire module, including the packet buffers and `saveBuffer`, up to but excluding `saveModuleEnd`. The [counter source](counter.asm) shows how to map cartridge bank 1 at `#C000`, copy the code to `#8000` and jump there.

- Keep bank zero mapped at `#0000`, ASIC registers unmapped and interrupts disabled during SDK calls. Treat AF, BC, DE and HL as scratch registers.
- Keep the module, stack and buffers outside `#0000–#3FFF` and the Navigator handoff area `#7000–#708A`.
- Preserve the handoff until initialisation. If the intro, screen clear or unpacker needs that RAM first, copy all 139 bytes elsewhere before overwriting it and restore them to `#7000` before calling `saveInit`. A relocated copy alone is insufficient for the unmodified SDK.
- Keep the initialised module and its writable state intact across retries, level loads and returns to the title screen.

### 3. Initialise once and validate

Call `saveInit` once on cold entry. The return value in A is also stored in `saveDevice`.

| Value | Result |
| --- | --- |
| 0 | No usable save device. Ignore `saveBuffer` and play using RAM only. |
| 1 | PicoGX detected. The first `N` bytes are in `saveBuffer`. |
| 2 | Navigator handoff accepted. The first `N` bytes are in `saveBuffer`. |

The routine consumes the M4 signature. If it is absent, the SDK probes PicoGX. A recognised M4 signature with an invalid handle, length or ID disables saving. Calling `saveInit` again on a retry can lose the M4 handle.

Before permitting writes, distinguish a blank record from an existing valid record. For populated records, check the ID, version, ranges and any checksum or other integrity fields. If validation fails, keep the session in RAM and skip all commits. Navigator checks the size and ID but cannot validate your game's internal format.

### 4. Commit at a safe point

When progress changes, assemble all `N` bytes in `saveBuffer`, beginning with the same four ID bytes. Call `saveCommit` at a suitable point such as game over. Reuse the initialised module for later updates. Avoid per-frame writes.

The routine skips writes if the device is zero or the outgoing ID differs. It does not return a confirmed storage result. Keep the working state in RAM. Neither an atomic replacement nor an automatic backup is provided.

## v1 byte layout

Offsets and addresses below are hexadecimal. The full 16 KiB save stays on the card. Navigator passes only the declared prefix to the game.

| Bank zero offset | Contents |
| --- | --- |
| `3FF0–3FF5` | ASCII `M4SAVE` |
| `3FF6` | Interface version `01` |
| `3FF7` | Record length `N` from `10` to `80` hex |
| `3FF8–3FFB` | Four ASCII game ID bytes |
| `3FFC–3FFF` | ASCII `M4OK` |

| Plus RAM | Contents |
| --- | --- |
| `7000–7003` | ASCII `M4S1`, published last |
| `7004–7005` | Open M4 handle and its bitwise complement |
| `7006` | Record length `N` |
| `7007–700A` | Four ASCII game ID bytes |
| `700B` onwards | `N` bytes from save offset zero |

Navigator reads and validates the record, uploads the cartridge, reopens the existing file for update with mode `#83`, rechecks the size and compares the record before publishing the handoff and booting via `CTR`.

The M4 commit sequence uses `SEEK 0`, `WRITE N`, `SEEK #2001` and `READ 1` on that same handle to encourage sector writeback. PicoGX uses commands 5 (read), 6 (write) and 7 (stop), as described in [Programming.md](https://github.com/Neo2003/PicoGX/blob/master/Programming.md).

## Testing a release build

- Start with a unique filename and no save. Browse without launching, then launch through `|NAV`. Check for exactly one 16,384-byte file under `/saves/`.
- Save twice in one session, return to the title screen, play again and check the latest progress after a cold restart.
- Test your own release CPR on both devices. Back up the destination save, copy the whole 16 KiB file into the PicoGX card's root `/saves/` folder, load it and save new progress. Copy the updated file back to `/saves/` on M4 and verify the new progress. With the counter, alternating M4 → PicoGX → M4 → PicoGX should give counts 1, 2, 3, 4. This sequence passed in CPCSyntaxError with the patched M4 build and Navigator v1.0. Repeat on physical hardware before release.
- With disposable files, test a wrong size, a foreign ID and a damaged record with the right ID. Verify that no invalid record is overwritten. Also check the game remains playable without a save device.
- Test the final CPR after packing. If progress vanishes during startup, check bank zero's marker, the lifetime of the handoff at `#7000` and whether the game overwrites the initialised module.

### Optional delayed diagnostics

```sh
rasm counter.asm -DWAIT_M4=1 -DSHORT_RECORD=1 -oc WAIT16.CPR
rasm counter.asm -DWAIT_M4=1 -oc WAIT128.CPR
```

These variants show yellow for about three seconds before committing, then pulse the border. The centre shows the record state. A pulse confirms the CPU is running. Check persistence on the next launch. The inverted count is at offset 15 for WAIT16 and 127 for WAIT128. Use distinct filenames for the two formats.
