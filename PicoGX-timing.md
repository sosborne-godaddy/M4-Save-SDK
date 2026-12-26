# PicoGX write timing and optional RAM callback

Universal saveWrite and legacy saveCommit apply these delays automatically on a standard 4 MHz Amstrad Plus. Existing callers need only rebuild and check RAM allocations. A game using a private copy of the library must update that copy first.

1. After WRITE, wait about 1 ms before the first data byte.
2. After the write STOP, remain in RAM for 12 intervals of approximately 20 ms each. No cartridge access takes place during these intervals.
3. Universal then checks the boot opcode and M4SAVE marker as before. It can stall if the mapping never returns. Legacy v1 returns after the delay.

The delays apply only to PicoGX writes. M4 and read-only operations skip them. The wait gives the device time to finish but cannot prove the file reached the SD card. Let card activity finish before power-off. The loops assume a standard Plus clock. Accelerating the CPU shortens the waits.

## Optional callback

Leave SAVE_PICO_TICK undefined for the default blocking wait. To enable the hook, define it before including the library. The following RASM example assumes your game reserves #A000 for the routine and #A100 for a diagnostic byte.

```asm
SAVE_PICO_TICK equ #a000
; Include the SDK in the usual location. Copy the following routine
; to #A000 before calling saveWrite or saveCommit.
tickImage:
    ld (#a100),a
    ret
tickImageEnd:
```

Copy tickImageEnd minus tickImage bytes from tickImage during game setup. The example stores the current index and finishes with 11 at #A100. The integration test in Universal/check_universal.py includes a complete copy and trace example.

- The hook is called with A = 0 through 11, once at the start of each interval. It can clobber AF, BC, DE and HL. Preserve IX, IY, alternate registers and the stack. Allow four extra stack bytes for the saved counter and return address, plus your own stack usage.
- Keep interrupts disabled and the memory mapping unchanged. Return with RET. Run entirely in mapped RAM, including all code, data, stack and any routines called. Avoid cartridge reads, firmware calls, HALT, EI, bank switching and nested saves. Do not overwrite the record, library or device state.
- Keep the hook short. Its runtime adds to each interval. This is a software delay, not a VSYNC clock. It does not run during checksum calculation, data transfer, the initial WRITE delay or mapping recovery.
- For audio, prepare register frames in RAM before saving and send one per callback. Advance the normal player accordingly to avoid replaying them. For animation, use RAM-resident data with the current mapping. The SDK does not automatically play sound or update graphics.

## Hardware check

Back up existing saves and use a fresh test filename. On PicoGX firmware 1.2.3 launch UNIVERSAL.cpr, wait for SD activity to finish and power cycle between launches. Expect white, cyan, then green. Try counter.cpr separately and expect white then green. For a game integration, check a long session, two new records in one session and restoration after power-off.
