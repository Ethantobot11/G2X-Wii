# G2X-Wii

Wii port of [G2X-WiiU](https://github.com/Ethantobot11/G2X-WiiU) - a citro-style
2D game framework for Haxe on Nintendo consoles.

## Status

Work in progress scaffold.

- Based on the G2X-WiiU codebase/API (single-screen, no GamePad/DRC).
- Platform backend in `src/wii/`:
  - `Input.hx` - GameCube PAD + Wiimote WPAD buttons/sticks, Wiimote IR
    pointer mapped to 640x480 screen space and exposed as the "touch"
    surface (so `G2Input.touchX/Y` and `G2UIButton` hover/click work with
    the Wiimote; A / 1 / 2 acts as the click button).
  - `Time.hx` - libogc tick timer / `usleep` sleep.
  - `Storage.hx`, `ProcUI.hx` - stubs (Wii has no ProcUI).
- Default logical resolution is 640x480 (4:3 TV).

## Building (Wii)

Requires Haxe 4.2+ with the dual-target `hxcpp-wiiu` fork
(https://github.com/Ethantobot11/hxcpp-wiiu) and devkitPro with devkitPPC
+ libogc + wiiuse + SDL2-for-Wii portlibs.

```
haxelib dev hxcpp <path to hxcpp-wiiu>
haxelib dev g2x <path to G2X-Wii>
haxelib run hxcpp setup
```

Then in a project that uses g2x:

```
haxe build.hxml      # -D wii -D sdl -D sdl_image -D sdl_mixer
```

Output: `export/Main.elf` and `export/Main.dol` (via `elf2dol`).

## TODO

- Confirm SDL2-Wii backend/renderer init flags for devkitPPC + libogc.
- Nunchuk/Classic controller mappings and analog support.
- Romfs/content loading and SD/USB storage conventions.
- Make hxcpp runtime paths fully Wii-safe (most already share the Wii U
  big-endian PPC paths).
- Test on real hardware / Dolphin.

## License

MIT (see LICENSE).
