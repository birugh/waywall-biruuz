# waywall-biruuz

Waywall config for Minecraft speedrunning on Linux and Wayland. This is a personal fork of [arjuncgore/waywall_generic_config](https://github.com/arjuncgore/waywall_generic_config) with tweaks for thin, wide, tall, and eye zoom measurement, keyboard remaps for crafting, and built-in Ninjabrain Bot and Paceman launchers.

## Requirements

- Linux with Wayland and a working Waywall install.
- Minecraft 1.16.1 for the F3 mirror listener behavior described below.
- Python 3, used by `scripts/f3_release_listener.py`.
- Java, used to launch Ninjabrain Bot and Paceman from `resources/`.
- For lint, tests, and doc generation: LuaJIT, `just`, and Python 3.

## Install

Back up an existing config first:

```bash
mv ~/.config/waywall ~/.config/waywall.bak
```

Clone the repo with its submodule into the Waywall config path:

```bash
git clone --recurse-submodules git@github.com:birugh/waywall-biruuz.git ~/.config/waywall
```

For HTTPS, use `https://github.com/birugh/waywall-biruuz.git` in place of the SSH URL. If you already have a plain clone, fetch the submodule with:

```bash
git submodule update --init --recursive
```

`~/.config/waywall` is the live config. Waywall reads it on start and on reload. Mirror config reloads with `Ctrl-Shift-R`; other Lua changes need a Waywall restart.

## Default keybinds

| Key | Action |
| --- | --- |
| `Shift-F5` | Toggle thin resolution (340x1080) |
| `Shift-F6` | Toggle wide resolution (1920x300) |
| `Shift-F10` | Toggle tall resolution (384x16382) |
| `Shift-F7` | Toggle eye zoom resolution (384x16384) |
| `Shift-O` | Toggle fullscreen |
| `Shift-F1` | Launch or show Paceman |
| `Shift-F8` | Launch Ninjabrain Bot, or toggle its visibility when running |
| `Shift-F9` | Toggle keyboard remaps and chat mode |
| `Ctrl-Shift-R` | Reload mirror config |
| `Shift-I` | Show or hide the keybind help text |

All of these live in `config/macros.lua`, except `Ctrl-Shift-R` and `Shift-I`, which are handled in `main.lua` and the actions module. Fullscreen, Paceman, Ninjabrain Bot, and the help overlay only respond while remaps are on; the resolution keys work in both modes. Set `debug_text = true` in `config/looks.lua` to show the startup help text. The remaps table is in `remaps.lua`; its generated key list is in [docs/remaps.md](docs/remaps.md), and the macro groups are in [docs/macros.md](docs/macros.md).

## What this fork changes

Resolution macros stay active when remaps are off. Turning off keyboard remaps for chat does not disable thin, wide, or tall, so you do not have to toggle remaps back on for F3 search or measuring.

Mirrors for e-counter and percentages are separate entries for thin and tall. Each can have its own position, size, and enabled state. Percentage and e-counter mirrors can also use color keying to drop the background and show clean numbers.

Keyboard remaps cover fast crafting shortcuts such as `ow`, `wo`, `got`, `ket`, `rm`, `tn`, `sh`, `ie`, `wi`, `be`, `bre`, `br`, `bo`, `sb`, `el`, `fl`, `pp`, and `esp`. They also move the pie chart root key and word deletion, and map extra mouse buttons to pie chart and word selection.

Ninjabrain Bot and Paceman are included as jars in `resources/` and start automatically. Disable autostart in `config/misc.lua` with `autostart_ninbot` or `autostart_paceman`.

The mcsr sensitivity calculator is bundled as the `scripts/mcsr-calcsens` submodule. Sensitivities for normal and eye zoom modes are set in `config/misc.lua`.

F3 handling uses `scripts/f3_release_listener.py`. When F3 is released without a Minecraft debug chord, the listener sends `F24`, which toggles the F3 mirror resolution set by `f3_res`. The listener uses the same chord rules as Minecraft 1.16.1. A chord counts only when the combo key is pressed while F3 is held, and keys released while F3 is held do not count. `F3+F4` has the MC-183776 quirk, so the listener skips one F3 press afterward. With remaps off, the listener reads `~/.cache/waywall/remaps-state`, written by the remaps toggle, and uses the raw 1.16.1 chord keys instead of the remapped ones. Keep `CHORD_KEYS` and `CHORD_KEYS_RAW` in the listener synced with `remaps.lua` if you change remaps.

## Configuration

User settings are split across files in `config/`:

- `config/looks.lua`: resolutions, colors, background image toggle, Ninjabrain Bot anchor and opacity, debug text.
- `config/mirrors.lua`: mirror shader toggle, measuring overlay mode, and custom mirror entries.
- `config/macros.lua`: resolution keys, startup and in-game action keys.
- `config/keyboard.lua`: XKB layout options and the on-screen remaps-off indicator.
- `config/misc.lua`: sensitivity changes, autostart flags, resize animations.

The full field reference is generated from `modules/config_schema.lua` and lives in [docs/config.md](docs/config.md). To add or change a config key, update the file in `config/` and its entry in `modules/config_schema.lua`, then regenerate the reference and run the linter:

```bash
luajit scripts/gen-docs.lua config
just lint
```

`README-CONFIG.md` is the upstream README kept for reference. Some paths and names in it describe the older upstream layout; use [docs/config.md](docs/config.md) for this fork's settings.

## Development

`just` runs the checks from the repo root:

```bash
just lint        # validate config against modules/config_schema.lua
just test        # lint + Lua smoke test + F3 listener Python tests
just test-lua    # Lua smoke test only
just test-python # F3 listener tests only
```

`luajit scripts/gen-docs.lua` regenerates `docs/config.md`, `docs/remaps.md`, and `docs/macros.md`; `luajit scripts/gen-docs.lua config` regenerates only the config reference. For the module layout, mirror and shader flow, and reload behavior, see [docs/architecture.md](docs/architecture.md).

## Documentation

- [Config reference](docs/config.md)
- [Architecture](docs/architecture.md)
- [Remaps](docs/remaps.md)
- [Macros](docs/macros.md)
- [Upstream README](README-CONFIG.md)

## Credits

Based on [waywall_generic_config](https://github.com/arjuncgore/waywall_generic_config) by arjuncgore, which grew from a config by dariasc.
