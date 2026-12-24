# M4 Save SDK v2.0.0

M4SAVE v2 supports records anywhere in a 16 KiB save file. Existing M4SAVE v1 games and saves need no changes. Games must implement M4 support to save through either launcher.

Start with the [v2 integration guide](https://github.com/sosborne-godaddy/M4-Save-SDK/blob/v2.0.0/V2/README.md). The ZIP contains both SDK versions. FULLTEST is an M4-only example. Back up saves and start without an existing FULLTEST.SAV as described in the guide.

On a physical Amstrad Plus, the v2 test builds exchanged two full 16 KiB patterns across power cycles. A dual-save game loaded an M4 save on PicoGX, saved a settings change there and restored it on M4 without conversion. The stable ROMs also passed the v1 counter and v2 full-file tests in CPCSyntaxError.

Related downloads include [M4-Navigator](https://github.com/sosborne-godaddy/M4-Navigator/releases/tag/v1.3.0) and [M4RUN](https://github.com/sosborne-godaddy/M4RUN/releases/tag/v1.1.0).
