# M4-Save-SDK v2.0.0-preview.1

M4SAVE v2 gives compatible cartridges access to all 16,384 bytes of a save. Existing v1 games keep their original interface. PicoGX-only games still need M4 integration.

Start with the [v2 integration guide](https://github.com/sosborne-godaddy/M4-Save-SDK/blob/v2.0.0-preview.1/V2/README.md). The ZIP contains both SDK versions. FULLTEST is an M4-only example. Back up saves and start without an existing FULLTEST.SAV as described in the guide.

On a real Amstrad Plus with M4 WiFi, FULLTEST went from white in Navigator to cyan in M4RUN to green in Navigator, with a power cycle between launches. Each launcher verified all 16,384 bytes written by the other. The v1 counter also resumed in both directions in CPCSyntaxError.

Related downloads include [M4-Navigator](https://github.com/sosborne-godaddy/M4-Navigator/releases/tag/v1.3.0-preview.1) and [M4RUN](https://github.com/sosborne-godaddy/M4RUN/releases/tag/v1.1.0-preview.1).
