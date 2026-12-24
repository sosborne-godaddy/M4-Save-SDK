# M4 Save SDK v2.1.0

The Universal Save SDK is the recommended starting point for new Amstrad Plus games targeting both PicoGX and M4 WiFi. The ZIP includes the universal library, example cartridges, documentation and the existing v1 and v2 interfaces.

## Getting started

1. Open the [universal guide](https://github.com/sosborne-godaddy/M4-Save-SDK/blob/v2.1.0/Universal/README.md) and include `Universal/DualSave.asm` once.
2. Choose a unique four-character game ID. Use the same ID on both devices. A filename selects the save, while the ID helps prevent a different game from overwriting it.
3. Call `saveInit` to detect the device and load progress. Call `saveWrite` when progress changes.

On M4 use [Navigator v1.3.0](https://github.com/sosborne-godaddy/M4-Navigator/releases/tag/v1.3.0) or [M4RUN v1.1.0](https://github.com/sosborne-godaddy/M4RUN/releases/tag/v1.1.0) or later. Existing games can retain their current interfaces and save formats. The new header includes a game ID, version, length and CRC-16. Moving an existing game to that header requires a compatible layout or a migration.

## Testing

The 367-byte UNIVERSAL.cpr example passed a physical PicoGX to M4 to PicoGX round trip without conversion. The 16,374-byte maximum payload was tested in CPCSyntaxError only. One byte at the end of the 16 KiB file is reserved because the tested emulator can drop the last byte on PicoGX writes.

Use UNIVERSAL.cpr for the new example, FULLTEST.cpr for the low-level v2 M4 transport and counter.cpr for the v1 dual-device example. Back up saves before testing.
