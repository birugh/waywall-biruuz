# Config reference

This file is generated from `modules/config_schema.lua` by `scripts/gen-docs.lua`. Edit the schema file; this file is overwritten on each run.

Regenerate it with `luajit scripts/gen-docs.lua config`. Run `just lint` after changing config keys or fields.

## Keys in `config/looks.lua`

| Key | Type | Description |
| --- | --- | --- |
| `bg_col` | hex string | Background color as a hex string, for example #010101. |
| `debug_text` | boolean | Show the startup help text on screen. |
| `eye_zoom_res` | { width, height } | Resolution used by eye zoom and the measuring window overlay. |
| `f3_res` | { width, height } | Resolution used when the F3 mirror is active. |
| `ninbot_anchor` | table | Ninjabrain Bot overlay anchor: position, x, and y. |
| `ninbot_anchor.position` | one of: topleft, top, topright, left, right, bottomleft, bottomright | Anchor corner or edge of the screen. |
| `ninbot_anchor.x` | number | Horizontal offset in pixels. |
| `ninbot_anchor.y` | number | Vertical offset in pixels. |
| `ninbot_opacity` | number | Ninjabrain Bot overlay opacity from 0 to 1. |
| `pie_chart_1` | hex string | Color for block entities in the pie chart shader. |
| `pie_chart_2` | hex string | Color for unspecified, destroy progress, and prepare in the pie chart shader. |
| `pie_chart_3` | hex string | Color for entities in the pie chart shader. |
| `resolution` | { width, height } | Default window resolution as { width, height } in pixels. |
| `tall_res` | { width, height } | Resolution used by the tall mode. |
| `text_col` | hex string | Text color used by the text, pie chart, and percentage shaders. |
| `thin_res` | { width, height } | Resolution used by the thin mode. |
| `toggle_bg_picture` | boolean | Use resources/background.png as the background instead of bg_col. |
| `wide_res` | { width, height } | Resolution used by the wide mode. |

## Keys in `config/mirrors.lua`

| Key | Type | Description |
| --- | --- | --- |
| `custom` | table of mirror entries | List or map of custom mirror entries. Each entry is described by the mirror fields below. |
| `stretched_measure` | boolean | Use resources/stretched_overlay.png for the measuring window instead of resources/measuring_overlay.png. |
| `use_shaders` | boolean | Compile and register the color shaders used by mirrors. |

## Keys in `config/macros.lua`

| Key | Type | Description |
| --- | --- | --- |
| `eye_zoom` | table | Keybind and flags for the eye zoom resolution action. |
| `eye_zoom.f3_safe` | boolean | Skip the action while F3 is held. |
| `eye_zoom.ingame_only` | boolean | Run the action only while in a world. |
| `eye_zoom.key` | keybind string | Key that triggers the action. |
| `eye_zoom.passthrough` | boolean | Return false so the key press reaches the game. |
| `f3` | table | Keybind and flags for the F3 resolution toggle. |
| `f3.f3_safe` | boolean | Skip the action while F3 is held. |
| `f3.ingame_only` | boolean | Run the action only while in a world. |
| `f3.key` | keybind string | Key that triggers the action. |
| `f3.passthrough` | boolean | Return false so the key press reaches the game. |
| `launch_paceman_key` | keybind string | Keybind that launches or shows Paceman. |
| `tall` | table | Keybind and flags for the tall resolution action. |
| `tall.f3_safe` | boolean | Skip the action while F3 is held. |
| `tall.ingame_only` | boolean | Run the action only while in a world. |
| `tall.key` | keybind string | Key that triggers the action. |
| `tall.passthrough` | boolean | Return false so the key press reaches the game. |
| `thin` | table | Keybind and flags for the thin resolution action. |
| `thin.f3_safe` | boolean | Skip the action while F3 is held. |
| `thin.ingame_only` | boolean | Run the action only while in a world. |
| `thin.key` | keybind string | Key that triggers the action. |
| `thin.passthrough` | boolean | Return false so the key press reaches the game. |
| `toggle_fullscreen_key` | keybind string | Keybind that toggles fullscreen. |
| `toggle_ninbot_key` | keybind string | Keybind that toggles Ninjabrain Bot. |
| `toggle_remaps_key` | keybind string | Keybind that toggles keyboard remaps. |
| `wide` | table | Keybind and flags for the wide resolution action. |
| `wide.f3_safe` | boolean | Skip the action while F3 is held. |
| `wide.ingame_only` | boolean | Run the action only while in a world. |
| `wide.key` | keybind string | Key that triggers the action. |
| `wide.passthrough` | boolean | Return false so the key press reaches the game. |

## Keys in `config/keyboard.lua`

| Key | Type | Description |
| --- | --- | --- |
| `remaps_text_config` | table | Text overlay shown when remaps are off. |
| `remaps_text_config.color` | hex string | Text color as a hex string. |
| `remaps_text_config.size` | number | Text size. |
| `remaps_text_config.text` | string | Overlay text. |
| `remaps_text_config.x` | number | Horizontal position in pixels. |
| `remaps_text_config.y` | number | Vertical position in pixels. |
| `xkb_config` | table | XKB keymap applied while remaps are active. |
| `xkb_config.enabled` | boolean | Enable the XKB keymap. |
| `xkb_config.layout` | string | XKB layout name, for example mc. |
| `xkb_config.options` | string | XKB options, for example caps:none. |
| `xkb_config.rules` | string | XKB rules file name. Optional. |
| `xkb_config.variant` | string | XKB variant name. |

## Keys in `config/misc.lua`

| Key | Type | Description |
| --- | --- | --- |
| `autostart_ninbot` | boolean | Start Ninjabrain Bot on load. |
| `autostart_paceman` | boolean | Start Paceman on load. |
| `enable_resize_animations` | boolean | Write ~/.resetti_state and sleep 17 ms during resolution changes. |
| `sens_change` | table | Mouse sensitivity per resolution mode. |
| `sens_change.enabled` | boolean | Change sensitivity when the resolution changes. |
| `sens_change.eye_zoom` | number | Sensitivity for eye zoom. |
| `sens_change.normal` | number | Sensitivity for thin, wide, tall, and F3 modes. |

## Optional keys

These keys work but are not present in the default config files.

| Key | Type | Description |
| --- | --- | --- |
| `reload_mirrors_key` | keybind string | Keybind that reloads config/mirrors.lua and the mirror, shader, and overlay modules. Default is Ctrl-Shift-R. |

## Mirror fields

Each entry in `custom` is a table with these fields.

| Field | Type | Description |
| --- | --- | --- |
| `color_key` | string | Color key passed to res_mirror. |
| `depth` | number | Draw depth passed to res_mirror. Default is 2. |
| `dst` | table | Destination rectangle on screen. |
| `dst.h` | number | Height in pixels. Required when scale is missing. |
| `dst.scale` | number | Scale factor applied to src width and height when w or h is missing. |
| `dst.w` | number | Width in pixels. Required when scale is missing. |
| `dst.x` | number | Left edge in pixels. |
| `dst.y` | number | Top edge in pixels. |
| `enabled` | boolean | Set to false to skip this mirror. |
| `res` | resolution alias, { width, height }, or list of them | Source resolution: a name from thin, tall, eye_zoom, wide, f3; a { width, height } pair; or a list of them. Missing means cfg.resolution. |
| `shader` | shader name or shader table | Built-in shader name or a shader table described by the shader fields below. |
| `src` | table | Source rectangle in the source resolution. |
| `src.h` | number | Height in pixels. |
| `src.w` | number | Width in pixels. |
| `src.x` | number | Left edge in pixels. |
| `src.y` | number | Top edge in pixels. |

## Shader fields

A mirror `shader` table uses these fields. The `type` field selects the shader kind.

| Field | Type | Applies to | Description |
| --- | --- | --- | --- |
| `color` | hex string | both | Output text color as a hex string. |
| `color_filter` | hex string | color_filter | Source color to match before recoloring. Defaults to color or #ffffff. |
| `compact` | boolean | text | Accepted by text shaders but currently unused. |
| `line_h` | number | both | Line height in pixels for the color_filter shader. Accepted by text shaders but currently unused there. Default is 16.0. |
| `source_color` | boolean | both | Keep the original text color instead of replacing it with color. |
| `target_colors` | list of hex strings | text | Colors treated as text. Defaults to #DDDDDD, #E96D4D, and #45CB65. |
| `text_background` | table | both | Background drawn behind text. |
| `text_background.color` | hex string | both | Background color as a hex string. Default is #000000. |
| `text_background.darken` | number | both | Darkening factor when source_color is true. Default is 0.25. |
| `text_background.size` | number | both | Stroke width or shadow offset in pixels, clamped to 1 through 4. Default is 1. |
| `text_background.source_color` | boolean | both | Darken the source text color instead of using the background color. |
| `text_background.type` | one of: none, shadow, stroke | both | Background style: none, shadow, or stroke outline. |
| `threshold` | number | both | Color match tolerance. Default is 0.01 for color_filter and 0.005 for text. |
| `type` | one of: text, color_filter | both | Shader kind. text registers a text_styled_N shader; color_filter registers a color_filter_N shader. |

## Example mirrors

Text shader mirror with a stroke outline:

```lua
{
    res = "f3",
    src = { x = 336, y = 691, w = 20, h = 30 },
    dst = { x = 938, y = 868, scale = 2 },
    shader = {
        type = "text",
        color = "#ff0000",
        text_background = {
            type = "stroke",
            color = "#ffffff",
            size = 1,
        },
    },
},
```

Color filter shader mirror:

```lua
{
    res = "f3",
    src = { x = 1828, y = 860, w = 25, h = 31 },
    dst = { x = 1650, y = 720, scale = 8 },
    shader = {
        type = "color_filter",
        color_filter = "#4de1ca",
        color = "#87ffec",
        text_background = {
            type = "shadow",
            color = "#133832",
        },
    },
},
```
