# M4SAVE v2 SDK

**Starting a new dual-device game?** Use the [Universal Save SDK](../Universal/README.md) and [choose a unique game ID](../Universal/README.md#choose-a-unique-game-id). This lower-level guide is for developers who manage their own file layout and PicoGX support.

Use v2 when a game needs more than the first 128 bytes of its 16 KiB save. Install [M4 Navigator](https://github.com/sosborne-godaddy/M4-Navigator) v1.3.0 or [M4RUN](https://github.com/sosborne-godaddy/M4RUN) v1.1.0 or later. Earlier stable releases only support v1.

Downloads for [M4-Navigator](https://github.com/sosborne-godaddy/M4-Navigator/releases/tag/v1.3.0) and [M4RUN](https://github.com/sosborne-godaddy/M4RUN/releases/tag/v1.1.0).

## PicoGX timing in SDK v2.1.1

This low-level M4 transport is unchanged. Games using their own PicoGX code should review the [write timing guidance](../PicoGX-timing.md). The bundled Universal and legacy v1 libraries apply the new delays when you rebuild your game with them.

## Hardware validation

On a physical Amstrad Plus, the v2 test builds exchanged two full 16 KiB patterns across power cycles. A dual-save game loaded an M4 save on PicoGX, saved a settings change there and restored it on M4 without conversion. The stable ROMs also passed the v1 counter and v2 full-file tests in CPCSyntaxError.

On 24 December 2026 an Amstrad Plus with an M4 completed the following sequence with power off between launches.

| Launcher | Colour | What the cartridge did |
| --- | --- | --- |
| NAV | White | Found a blank save and issued pattern 1 |
| M4RUN | Cyan | Verified all 16,384 bytes of pattern 1 and issued pattern 2 |
| NAV | Green | Verified all 16,384 bytes of pattern 2 without writing again |

Both launchers therefore read a full save written by the other after a cold boot. This test covers the M4 transport only. A dual-device game still needs its PicoGX load and save routines and a common file format.

## Hardware check

1. Back up the current launcher ROMs. For this two-launcher test, install M4-Navigator-v1.3.0.ROM and M4RUN.ROM in place of the two launchers. Players only need one launcher for ordinary use. Do not leave a second copy of either RSX enabled. Keep the M4 ROM enabled. Reset to a fresh BASIC prompt.
2. Copy FULLTEST.cpr into a test folder on the M4. Keep the exact filename. Start without FULLTEST.SAV either beside it or in the root /saves folder. Move any previous test save somewhere safe first. No game or personal save is needed.
3. Launch FULLTEST.cpr with |NAV. White means it saw a blank file and sent the first pattern. Wait for SD activity to finish and give it a few more seconds before switching off.
4. Power on. Enter the same folder if needed and run |M4RUN,"FULLTEST.cpr" from BASIC. Bright cyan means it verified every byte and sent a different second pattern. Wait as above and power off.
5. Power on and launch again with |NAV. Green means the complete second pattern was recovered. The cartridge stops on each colour intentionally. Further launches should stay green.

White and cyan report writes attempted. Only the following cold launch checks persistence. White again means the previous write did not survive or another file was selected. Red means a pattern mismatch. Magenta means no usable handoff. If a launcher prints an error, record the exact message. Keep the test file for diagnosis. Restore your usual launcher ROMs when finished.

## Handoff layout

The declaration occupies the final 16 bytes of bank 0. It is ASCII M4SAVE, version byte 02, block size byte 80 hex, four ID bytes, then ASCII M4OK. M4SAVE v2 uses a fixed 16 KiB file, with the ID in its first four bytes when populated. The game must validate its own record before writing. The two blank forms are entirely 00 or entirely FF. Files of another size or ID, and blank prefixes with nonblank tails, are refused. Use a distinct, nonblank ASCII ID for each game. Older launchers do not provide a v2 handoff.

| Address (hex) | Contents |
| --- | --- |
| 4000-7FFF | All 16,384 original bytes in file order |
| 8000-8003 | M4S2, published last and consumed once |
| 8004-8005 | Descriptor and its complement |
| 8006-8009 | Four-byte game ID |
| 800A-800B | Size 4000 hex, little endian |

At startup leave the ASIC window unmapped and consume the data before using this RAM for graphics, unpacking or game code. The test runs from bank zero with interrupts disabled. A game can copy only the ranges it needs and reclaim the rest. V1 retains the 7000 handoff and its original 16-128 byte record length.

The launchers use the usual shared and adjacent save locations, exclusive creation, first-block validation and a second check after upload. They then stream the remaining blocks with the same open handle before CTR. Navigator stages offsets 0000-0FFF at 3000 and 2E00-3FFF at 1000 to keep its ROM selection variables and transport alive. The resident code copies both spans into place just before boot. M4RUN checks free BASIC RAM and a standard screen layout before using the destination. Use a fresh BASIC session.

## Integrating a cartridge

Build the example from this directory with RASM.

```text
rasm fulltest.asm -oc FULLTEST.cpr
```

Reserve two writable bytes outside your save buffer, stack and any RAM your game clears. Keep the handle intact for the entire session. The example ends bank zero with the following code. Replace V2FT with your own four-byte ID.

```asm
handle equ #8100
writeCount equ #8101
    include "sdk.asm"
    include "marker.asm"
    db "V2FT","M4OK"
    assert $==#4000
```

1. Follow the startup mapping in `fulltest.asm`. Call `fullInit` once before reusing the handoff RAM. Carry set means the descriptor, ID and length passed the handoff checks. On carry clear, skip M4 writes and use your normal device detection or play without saving.
2. Validate the actual bytes at #4000 before accepting progress. Check the entire buffer for a blank file before initialising defaults. For existing saves check your own ID, version, bounds and any checksum. Leave unrecognised data untouched.
3. Call `fullWrite` with HL pointing at the source, DE holding the file offset and A holding 1 to 128 bytes. Carry clear means stop. Carry set means the request was issued. HL advances by the count and DE stays unchanged. Advance DE yourself. Treat AF and BC as clobbered. Keep interrupts disabled during each transfer and restore the caller's interrupt state safely.
4. After the last chunk call `fullFinish` with D set to #20 if the last byte was below offset #2000, otherwise #00. This seeks away and reads a byte to encourage writeback. There is no persistence acknowledgement or atomic replacement. Check the file on a later cold launch.

For example, a 367-byte record starting at zero takes three writes of 128, 128 and 111 bytes at offsets 0, 128 and 256. Leave the rest of the file untouched. For a full rewrite see the 128-block loop in `fulltest.asm`. The marker's 128 specifies the transfer size even for larger records.
