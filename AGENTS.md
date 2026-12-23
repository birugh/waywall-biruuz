# AGENTS.md

## What this repo is

`waywall-biruuz` — `birugh`'s fork of [arjuncgore/waywall_generic_config](https://github.com/arjuncgore/waywall_generic_config), a Waywall config for Minecraft speedrunning on Linux/Wayland: resolution macros (thin/wide/tall), pie-chart/e-counter mirrors, Ninjabrain Bot + Paceman launchers, keyboard remaps. The fork exists to carry the user's personal speedrunning tweaks on top of upstream. Changes are documented in `README.md` (speedrunning terms, Indonesian); the upstream README is kept as `README-CONFIG.md` — do not delete it.

The user communicates in Indonesian — respond in Indonesian.

Every file you write in this repo — code, comments, docs, commit messages — must be in English, even when the user writes in Indonesian.

**This fork is purely personal — never fetch or rebase from upstream.** No tracking, pulling, or syncing with `arjuncgore/waywall_generic_config` ever again.

## One repo, symlinked as the live config

`~/<folder-dotfiles>/waywall-biruuz` is the only repo (part of the user's dotfiles collection in `~/<folder-dotfiles>`). `~/.config/waywall` is a symlink to it, so edits in the repo are live immediately and there is nothing to sync. The old standalone clone sits at `~/.config/waywall.bak` — a backup, not edited.

**Never push to GitHub unless the user explicitly asks.**

## Module map

- `config/*.lua` — settings grouped by concern (`looks`, `mirrors`, `macros`, `keyboard`, `misc`). `init.lua` merges them and calls `main.lua`.
- `main.lua` — orchestrator: builds `deps`, calls modules in order (`tools` -> `shaders` -> `mirrors` -> `overlays` -> `resolutions` -> `actions`), wires listeners, owns `reload_mirrors`.
- `modules/tools.lua` — file reading, color compilation, process and sensitivity helpers.
- `modules/shaders.lua` — base shaders and `register_color_filter` / `register_text_styled`; starts name counters at zero on reload.
- `modules/mirrors.lua` — custom mirror loop, `res` resolution, stroke/shadow padding, `helpers.res_mirror` calls, cleanup.
- `modules/overlays.lua` — measuring, tall, wide, and thin `helpers.res_image` calls, cleanup.
- `modules/resolutions.lua` — resolution state, resize/F3 actions, `reset_f3`.
- `modules/actions.lua` — action table built from macro keybinds.
- `modules/config_schema.lua` — single source of truth for config keys, mirror fields, shader fields, and the dead-key allowlist.
- `docs/architecture.md` — module map, mirror/shader flow, live reload, and how to add fields or modules.

## Config schema, lint, and docs

- `modules/config_schema.lua` is the single source of truth. Every new or changed config key, mirror field, or shader field must have a schema entry.
- After a schema or config change, run `luajit scripts/gen-docs.lua config` to regenerate `docs/config.md`, and run `just lint`.
- `just lint` validates top-level keys, types, enums, mirror/shader fields, `res`/`src`/`dst` shapes, and dead keys (`cfg.<key>` references). A key kept on purpose without being read goes in `schema.dead_key_allowlist` with a comment.
- Never edit `docs/config.md` by hand; it is generated. `docs/remaps.md` and `docs/macros.md` are generated from `remaps.lua` and `config/macros.lua` by `luajit scripts/gen-docs.lua`.
- User-facing docs (`docs/`, README prose) use the humanizer skill style: direct, plain sentences, no decorative bold or closing claims. `AGENTS.md` does not use humanizer style; it is rule-oriented.

## Structure

- `init.lua` — entry point that merges `config/*.lua` and calls `main.lua` with remaps.
- `config/*.lua` — user-facing config (settings live here).
- `remaps.lua` — keyboard remaps.
- `main.lua` — code. Deliberate fork change: thin/wide/tall resize actions are NOT gated on chat mode (`remaps_active`) — different from upstream, do not "fix" it back. The `chat_mode_helper` gate was intentionally removed from `resize_helper`.
- `extras.lua` — extension hook.
- `docs/` — user-facing English docs: `architecture.md`, generated `config.md`, generated `remaps.md` and `macros.md`.
- `scripts/mcsr-calcsens` — git submodule (mcsr sensitivity calculator). Cloning the fork requires `--recurse-submodules`; a plain clone needs `git submodule update --init --recursive`. Updating it = commit the new submodule pointer (`git add scripts/mcsr-calcsens`).
- `.github/workflows/sync-1440.yml` — upstream's workflow (rebases the 1440 branch onto main). The fork has no 1440 branch, so the action fails harmlessly; leave it alone unless asked.

## Tests

Use the `justfile` in the repo root — do not run the test commands by hand.

- `just test` — runs `just lint`, the Lua smoke test (`luajit tests/run.lua`), and F3 listener Python tests.
- `just lint` — config lint (`luajit scripts/lint-config.lua`).
- `just test-lua` — Lua smoke test only.
- `just test-python` — F3 listener Python tests only (`scripts/f3_release_listener.py`).

Run `just test` after changing any Lua/Python code, keybinds, `remaps.lua`, the F3 listener, or config/schema files. All four recipes must pass.

## Gotchas

- **False-chord leak (`F3 → bug_keybind → release F3 → mirror opens`)** — the listener treats a key as a Minecraft debug chord, but the game does not, so the game opens the debug menu while the listener emits `KEY_F24` anyway (or the reverse: the listener skips it and the mirror stays closed). The listener reads keys before `remaps.lua`, so `CHORD_KEYS` holds the physical keys that waywall remaps to debug keys; when remaps are off it uses `CHORD_KEYS_RAW` (the raw 1.16.1 chord keys). Minecraft is 1.16.1: `F3+1/2/3`, `F3+L`, `F3+X`, and `F3+V` are not chords there. Do not add a key to a chord set unless the game really treats it as a debug chord in that remaps mode, and keep both sets in sync with `remaps.lua`.
- **Remaps toggle state** — `Shift-F9` (`cfg.toggle_remaps_key`) writes `on`/`off` atomically to `~/.cache/waywall/remaps-state` on load and after each toggle; `scripts/f3_release_listener.py` reads it to pick `CHORD_KEYS` vs `CHORD_KEYS_RAW`. Lua changes in `main.lua` and `modules/actions.lua` need a waywall restart/reload before the state file is written.
