# G2X-Wii

Scaffold port of [G2X-WiiU](https://github.com/Ethantobot11/G2X-WiiU) for the Nintendo Wii.

## Status

This is an initial scaffold, not a finished port.

- Based on the G2X-WiiU codebase/API.
- Platform backend folder: `src/wii/` (Wii/libogc stubs for input/time/storage).
- Single-screen rendering (no Wii U GamePad/DRC).
- SDL2 rendering path kept from G2X-WiiU; Wii-specific backend work is still needed.

## TODO

- Implement proper Wii input (Wiimote IR pointer as touch/cursor, Nunchuk/Classic, GameCube PAD).
- Confirm SDL2 Wii backend / renderer init flags for devkitPPC + libogc.
- Adapt storage paths and romfs/content loading for Wii SD/USB conventions.
- Make hxcpp toolchain/build files support both Wii U and Wii targets.
- Test on real hardware / Dolphin.

## License

MIT (see LICENSE).
