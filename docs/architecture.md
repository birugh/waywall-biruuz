# Architecture

This page describes how a config value reaches Waywall, how mirrors and shaders are built, and what to touch when you add a field or a module.

## Module map

```text
config/*.lua  ->  init.lua  ->  main.lua  ->  modules/*  ->  waywall
```

`config/` holds the settings split by concern: `looks.lua`, `mirrors.lua`, `macros.lua`, `keyboard.lua`, and `misc.lua`. Each file returns a table. `init.lua` merges those tables into one `cfg` table and passes it to `main.lua` with the remaps table from `remaps.lua`.

`main.lua` is the orchestrator. It builds `deps`, calls each module in order, attaches actions, and registers the waywall listeners. Module order matters:

1. `modules/tools.lua` — file reading, color compilation, process checks, sensitivity helpers.
2. `modules/shaders.lua` — compiles the base shaders and creates `register_color_filter` and `register_text_styled`.
3. `modules/mirrors.lua` — reads `cfg.custom`, resolves `res`, pads for stroke/shadow, and calls `helpers.res_mirror`.
4. `modules/overlays.lua` — places the measuring window and the thin, wide, and tall overlays with `helpers.res_image`.
5. `modules/resolutions.lua` — resolution state, resize actions, F3 state, and `reset_f3`.
6. `modules/actions.lua` — builds the keybind table from the macro keys.

`modules/config_schema.lua` is data only. It describes every config key and every mirror and shader field. `scripts/lint-config.lua` validates config against it, and `scripts/gen-docs.lua config` builds `docs/config.md` from it.

`extras.lua` is an extension hook called at the end of `main.lua`. `scripts/` holds tooling: the F3 release listener, the config linter, the doc generator, the mirror calculator, and the setup scripts.

## Mirror and shader flow

A mirror entry in `cfg.custom` moves through these steps:

1. `modules/shaders.lua` runs when `use_shaders` is true. It compiles the text, pie chart, and percentage shaders into `deps.config.shaders` using the colors from `cfg`.
2. For each entry in `cfg.custom`, `modules/mirrors.lua` checks `enabled`, `src`, and `dst`. If `dst` lacks width or height, it multiplies `src` by `dst.scale`.
3. When `shader` is a table, the shader type picks a registration function. `color_filter` calls `register_color_filter` and produces a shader named `color_filter_N`. `text` calls `register_text_styled` and produces `text_styled_N`. The function builds a GLSL header from the shader fields, appends the shader source from `shaders/`, and stores the result in `deps.config.shaders`.
4. A stroke or shadow background adds padding to `src` and `dst` before the mirror is created. The padding keeps the outline inside the mirrored region.
5. `res` is resolved to one or more target resolutions. Each target gets one `helpers.res_mirror` call with `src`, `dst`, `depth`, `color_key`, and the shader name.
6. `modules/overlays.lua` then calls `helpers.res_image` four times: the measuring window, the tall overlay, the wide overlay, and the thin overlay.

The shader registration order and the mirror loop order are deliberate. Names such as `color_filter_1` and `text_styled_1` depend on the order in which shader entries are registered.

## Live reload

`Ctrl-Shift-R` runs `deps.reload_mirrors` in `main.lua` by default. The reload does this:

1. Calls the overlay cleanup, then the mirror cleanup. Cancel functions run in reverse creation order, which matches the single cleanup list from before the module split.
2. Clears `package.loaded["config.mirrors"]`, `modules.shaders`, `modules.mirrors`, and `modules.overlays`.
3. Re-requires `config.mirrors` and copies its keys into `cfg`.
4. Re-requires the shader, mirror, and overlay modules in the same order as startup.

The shader module starts its name counters at zero again, so a reload registers the same `color_filter_N` and `text_styled_N` names. The mirror and overlay calls after a reload match the calls from startup.

## Adding a config field or module

To add or change a config field:

1. Add the field to the matching file in `config/`.
2. Add or update its entry in `modules/config_schema.lua`. Mark its `applies_to` list if it is shader-specific.
3. Run `luajit scripts/gen-docs.lua config` to regenerate `docs/config.md`.
4. Run `just lint` and `just test`.

The linter fails on unknown keys, wrong types, invalid enum values, mirror or shader fields that do not fit the shader type, bad `res`/`src`/`dst` shapes, and config keys that no code reads. If a key is kept on purpose without being read, add it to `schema.dead_key_allowlist` with a comment in the schema.

To add a module, return a function that takes `(cfg, deps)` and returns a table with any helpers or a `cleanup` function. Require it in `main.lua` in dependency order, store it in `deps`, and add it to `reload_mirrors` if its state must rebuild on reload. Add the file to the syntax check list in `tests/run.lua`.
