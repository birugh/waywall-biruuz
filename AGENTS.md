# AGENTS.md

## What this repo is

`waywall-biruuz` — `birugh`'s fork of [arjuncgore/waywall_generic_config](https://github.com/arjuncgore/waywall_generic_config), a Waywall config for Minecraft speedrunning on Linux/Wayland: resolution macros (thin/wide/tall), pie-chart/e-counter mirrors, Ninjabrain Bot + Paceman launchers, keyboard remaps. The fork exists to carry the user's personal speedrunning tweaks on top of upstream. Changes are documented in `README.md` (speedrunning terms, Indonesian); the upstream README is kept as `README-CONFIG.md` — do not delete it.

The user communicates in Indonesian — respond in Indonesian.

**This fork is purely personal — never fetch or rebase from upstream.** No tracking, pulling, or syncing with `arjuncgore/waywall_generic_config` ever again.

## One repo, symlinked as the live config

`~/<folder-dotfiles>/waywall-biruuz` is the only repo (part of the user's dotfiles collection in `~/<folder-dotfiles>`). `~/.config/waywall` is a symlink to it, so edits in the repo are live immediately and there is nothing to sync. The old standalone clone sits at `~/.config/waywall.bak` — a backup, not edited.

**Never push to GitHub unless the user explicitly asks.**

## Structure

- `init.lua` — user-facing config (settings live here).
- `remaps.lua` — keyboard remaps.
- `main.lua` — code. Deliberate fork change: thin/wide/tall resize actions are NOT gated on chat mode (`remaps_active`) — different from upstream, do not "fix" it back. The `chat_mode_helper` gate was intentionally removed from `resize_helper`.
- `extras.lua` — extension hook.
- `scripts/mcsr-calcsens` — git submodule (mcsr sensitivity calculator). Cloning the fork requires `--recurse-submodules`; a plain clone needs `git submodule update --init --recursive`. Updating it = commit the new submodule pointer (`git add scripts/mcsr-calcsens`).
- `.github/workflows/sync-1440.yml` — upstream's workflow (rebases the 1440 branch onto main). The fork has no 1440 branch, so the action fails harmlessly; leave it alone unless asked.

## Tests

Use the `justfile` in the repo root — do not run the test commands by hand.

- `just test` — Lua smoke test (`luajit tests/run.lua`) and F3 listener Python tests.
- `just test-lua` — Lua smoke test only.
- `just test-python` — F3 listener Python tests only (`scripts/f3_release_listener.py`).

Run `just test` after changing any Lua/Python code, keybinds, `remaps.lua`, or the F3 listener. All three recipes must pass.

## Gotchas

- **False-chord leak (`F3 → bug_keybind → release F3 → mirror opens`)** — the listener treats a key as a Minecraft debug chord, but the game does not, so the game opens the debug menu while the listener emits `KEY_F24` anyway (or the reverse: the listener skips it and the mirror stays closed). The listener reads keys before `remaps.lua`, so `CHORD_KEYS` holds the physical keys that waywall remaps to debug keys; when remaps are off it uses `CHORD_KEYS_RAW` (the raw 1.16.1 chord keys). Minecraft is 1.16.1: `F3+1/2/3`, `F3+L`, `F3+X`, and `F3+V` are not chords there. Do not add a key to a chord set unless the game really treats it as a debug chord in that remaps mode, and keep both sets in sync with `remaps.lua`.
- **Remaps toggle state** — `Shift-F9` (`cfg.toggle_remaps_key`) writes `on`/`off` atomically to `~/.cache/waywall/remaps-state` on load and after each toggle; `scripts/f3_release_listener.py` reads it to pick `CHORD_KEYS` vs `CHORD_KEYS_RAW`. Lua changes in `main.lua` and `modules/actions.lua` need a waywall restart/reload before the state file is written.
