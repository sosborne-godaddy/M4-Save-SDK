# M4 Save SDK v2.1.1

## PicoGX compatibility update

Midnight Run GX could freeze at game over while saving a new high score on PicoGX firmware 1.2.3. A game build with additional time around the write completed a 6,618 m run on real hardware and restored the score after a power cycle. The exact firmware cause remains unconfirmed.

This release applies the same precaution to both Universal and legacy v1 PicoGX writes. The libraries allow about 1 ms before sending data and about 240 ms after STOP. Universal still checks that cartridge ROM is visible before returning. An optional SAVE_PICO_TICK callback lets games run short RAM routines during the wait.

## Upgrading

Replace Universal/DualSave.asm or the legacy dual.asm, rebuild your game and check the RAM allocation against the new end symbol. The Universal example now uses 654 bytes without the callback. Keep your existing save format, game ID and filename. M4 writes, the low-level M4SAVE v2 library and launcher requirements are unchanged.

The previous hardware result was for Midnight Run GX. The new SDK examples passed emulator checks and still need confirmation on physical PicoGX hardware. The included PicoGX-timing.md explains the callback and hardware test steps.

## Downloads and documentation

Download **M4-Save-SDK-v2.1.1.zip** for the libraries, guides, examples and tests. The three example cartridges and SHA256SUMS.txt are also available separately.

- [Universal integration guide](https://github.com/sosborne-godaddy/M4-Save-SDK/blob/v2.1.1/Universal/README.md)
- [PicoGX timing and callback](https://github.com/sosborne-godaddy/M4-Save-SDK/blob/v2.1.1/PicoGX-timing.md)
- [Legacy v1 guide](https://github.com/sosborne-godaddy/M4-Save-SDK/blob/v2.1.1/V1.md)
- [Low-level M4SAVE v2 guide](https://github.com/sosborne-godaddy/M4-Save-SDK/blob/v2.1.1/V2/README.md)
