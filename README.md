# G2X-Wii

Wii port of [G2X-WiiU](https://github.com/Ethantobot11/G2X-WiiU) - a citro-style
2D game framework for Haxe on Nintendo consoles.

## Status

**Wii target builds and links successfully** with the hxcpp-wiiu fork
(`-D wii`): the example produces `Main.elf` and `Main.dol` (ELF→DOL via
`tools/elf2dol.py` in hxcpp-wiiu). Tested on Windows (devkitPro msys2 +
devkitPPC r50 + libogc 3.2.1 + wii-sdl2 2.28.5). Real-hardware / Dolphin
runtime testing is still pending.

What works today:

- Single-screen rendering (no Wii U GamePad/DRC), logical 640x480.
- GameCube PAD + Wiimote buttons/sticks (`src/wii/Input.hx`).
- Wiimote IR pointer mapped to 640x480 and exposed as the "touch" surface,
  so `G2Input.touchX/Y` and `G2UIButton` hover/click work by pointing the
  Wiimote (A / 1 / 2 is the click button).
- Nunchuk / Classic Controller analog sticks (`remoteStick*` /
  `remoteRightStick*`) and Classic buttons mapped into the VPAD-style
  gamepad bits, so a Classic controller plays the game directly.
- libogc tick timer / `usleep` sleep (`src/wii/Time.hx`).
- SDL2, SDL2_image, SDL2_mixer audio (aesnd/opusfile linked via the hxcpp
  wii toolchain).
- SD card access via `fatInitDefault()` in the hxcpp Wii `main()`; save/log
  paths use `sd:/`.

## Building (Wii)

Requires:

- Haxe 4.2+ and the dual-target fork: https://github.com/Ethantobot11/hxcpp-wiiu
- devkitPro with devkitPPC + these pacman packages:

      pacman -S libogc libfat-ogc wii-sdl2 wii-sdl2_image wii-sdl2_mixer

- `python3` on PATH (used by the `elf2dol.py` postlink step in hxcpp-wiiu).

Set up haxelib:

```
haxelib dev hxcpp <path to hxcpp-wiiu>
haxelib dev g2x <path to G2X-Wii>
```

Then, from a project that uses g2x (see `example/`):

```
haxelib run hxcpp setup        # once, to compile the hxcpp tools
haxe build.hxml                # -D wii -D sdl -D sdl_image -D sdl_mixer
```

Outputs: `build/Main.elf` and `build/Main.dol`. Load the `.dol` with the
Homebrew Channel, a USB loader, or Dolphin (`wiiload` can send `.elf`/`.dol`
over the network too).

## TODO

- Romfs/content loading conventions for Wii.
- Runtime smoke test on Dolphin / real hardware (Dolphin is installed and
  running locally; boot the built `Main.dol` to confirm the game starts).
- A CI workflow building the Wii target (needs devkitPro + libogc + wii-sdl2).

## License

MIT (see LICENSE).
