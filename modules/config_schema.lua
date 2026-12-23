-- ==== CONFIG SCHEMA ====
-- Metadata for every config key and mirror/shader field.
-- This module is pure data: lint and doc generation require it without waywall.
-- When you add or change a config key, update this file, regenerate
-- docs/config.md, and run `just lint`.

local schema = {}

-- Top-level keys in cfg, grouped by the config file that defines them.
-- Each entry: file, type, desc, and optional extras (fields, values, min, max).
schema.keys = {
    -- config/looks.lua
    resolution = {
        file = "config/looks.lua",
        type = "resolution",
        desc = "Default window resolution as { width, height } in pixels.",
    },
    thin_res = {
        file = "config/looks.lua",
        type = "resolution",
        desc = "Resolution used by the thin mode.",
    },
    wide_res = {
        file = "config/looks.lua",
        type = "resolution",
        desc = "Resolution used by the wide mode.",
    },
    eye_zoom_res = {
        file = "config/looks.lua",
        type = "resolution",
        desc = "Resolution used by eye zoom and the measuring window overlay.",
    },
    tall_res = {
        file = "config/looks.lua",
        type = "resolution",
        desc = "Resolution used by the tall mode.",
    },
    f3_res = {
        file = "config/looks.lua",
        type = "resolution",
        desc = "Resolution used when the F3 mirror is active.",
    },
    bg_col = {
        file = "config/looks.lua",
        type = "hex",
        desc = "Background color as a hex string, for example #010101.",
    },
    toggle_bg_picture = {
        file = "config/looks.lua",
        type = "boolean",
        desc = "Use resources/background.png as the background instead of bg_col.",
    },
    text_col = {
        file = "config/looks.lua",
        type = "hex",
        desc = "Text color used by the text, pie chart, and percentage shaders.",
    },
    pie_chart_1 = {
        file = "config/looks.lua",
        type = "hex",
        desc = "Color for block entities in the pie chart shader.",
    },
    pie_chart_2 = {
        file = "config/looks.lua",
        type = "hex",
        desc = "Color for unspecified, destroy progress, and prepare in the pie chart shader.",
    },
    pie_chart_3 = {
        file = "config/looks.lua",
        type = "hex",
        desc = "Color for entities in the pie chart shader.",
    },
    ninbot_anchor = {
        file = "config/looks.lua",
        type = "table",
        desc = "Ninjabrain Bot overlay anchor: position, x, and y.",
        fields = {
            position = {
                type = "enum",
                values = { "topleft", "top", "topright", "left", "right", "bottomleft", "bottomright" },
                desc = "Anchor corner or edge of the screen.",
            },
            x = { type = "number", desc = "Horizontal offset in pixels." },
            y = { type = "number", desc = "Vertical offset in pixels." },
        },
    },
    ninbot_opacity = {
        file = "config/looks.lua",
        type = "number",
        min = 0,
        max = 1,
        desc = "Ninjabrain Bot overlay opacity from 0 to 1.",
    },
    debug_text = {
        file = "config/looks.lua",
        type = "boolean",
        desc = "Show the startup help text on screen.",
    },

    -- config/mirrors.lua
    stretched_measure = {
        file = "config/mirrors.lua",
        type = "boolean",
        desc = "Use resources/stretched_overlay.png for the measuring window instead of resources/measuring_overlay.png.",
    },
    use_shaders = {
        file = "config/mirrors.lua",
        type = "boolean",
        desc = "Compile and register the color shaders used by mirrors.",
    },
    custom = {
        file = "config/mirrors.lua",
        type = "mirrors",
        desc = "List or map of custom mirror entries. Each entry is described by the mirror fields below.",
    },

    -- config/macros.lua
    thin = {
        file = "config/macros.lua",
        type = "macro",
        desc = "Keybind and flags for the thin resolution action.",
        fields = {
            key = { type = "keybind", required = true, desc = "Key that triggers the action." },
            f3_safe = { type = "boolean", desc = "Skip the action while F3 is held." },
            ingame_only = { type = "boolean", desc = "Run the action only while in a world." },
            passthrough = { type = "boolean", desc = "Return false so the key press reaches the game." },
        },
    },
    wide = {
        file = "config/macros.lua",
        type = "macro",
        desc = "Keybind and flags for the wide resolution action.",
        fields = {
            key = { type = "keybind", required = true, desc = "Key that triggers the action." },
            f3_safe = { type = "boolean", desc = "Skip the action while F3 is held." },
            ingame_only = { type = "boolean", desc = "Run the action only while in a world." },
            passthrough = { type = "boolean", desc = "Return false so the key press reaches the game." },
        },
    },
    eye_zoom = {
        file = "config/macros.lua",
        type = "macro",
        desc = "Keybind and flags for the eye zoom resolution action.",
        fields = {
            key = { type = "keybind", required = true, desc = "Key that triggers the action." },
            f3_safe = { type = "boolean", desc = "Skip the action while F3 is held." },
            ingame_only = { type = "boolean", desc = "Run the action only while in a world." },
            passthrough = { type = "boolean", desc = "Return false so the key press reaches the game." },
        },
    },
    tall = {
        file = "config/macros.lua",
        type = "macro",
        desc = "Keybind and flags for the tall resolution action.",
        fields = {
            key = { type = "keybind", required = true, desc = "Key that triggers the action." },
            f3_safe = { type = "boolean", desc = "Skip the action while F3 is held." },
            ingame_only = { type = "boolean", desc = "Run the action only while in a world." },
            passthrough = { type = "boolean", desc = "Return false so the key press reaches the game." },
        },
    },
    f3 = {
        file = "config/macros.lua",
        type = "macro",
        desc = "Keybind and flags for the F3 resolution toggle.",
        fields = {
            key = { type = "keybind", required = true, desc = "Key that triggers the action." },
            f3_safe = { type = "boolean", desc = "Skip the action while F3 is held." },
            ingame_only = { type = "boolean", desc = "Run the action only while in a world." },
            passthrough = { type = "boolean", desc = "Return false so the key press reaches the game." },
        },
    },
    toggle_fullscreen_key = {
        file = "config/macros.lua",
        type = "keybind",
        desc = "Keybind that toggles fullscreen.",
    },
    launch_paceman_key = {
        file = "config/macros.lua",
        type = "keybind",
        desc = "Keybind that launches or shows Paceman.",
    },
    toggle_ninbot_key = {
        file = "config/macros.lua",
        type = "keybind",
        desc = "Keybind that toggles Ninjabrain Bot.",
    },
    toggle_remaps_key = {
        file = "config/macros.lua",
        type = "keybind",
        desc = "Keybind that toggles keyboard remaps.",
    },

    -- config/keyboard.lua
    xkb_config = {
        file = "config/keyboard.lua",
        type = "table",
        desc = "XKB keymap applied while remaps are active.",
        fields = {
            enabled = { type = "boolean", desc = "Enable the XKB keymap." },
            layout = { type = "string", desc = "XKB layout name, for example mc." },
            rules = { type = "string", desc = "XKB rules file name. Optional." },
            variant = { type = "string", desc = "XKB variant name." },
            options = { type = "string", desc = "XKB options, for example caps:none." },
        },
    },
    remaps_text_config = {
        file = "config/keyboard.lua",
        type = "table",
        desc = "Text overlay shown when remaps are off.",
        fields = {
            text = { type = "string", desc = "Overlay text." },
            x = { type = "number", desc = "Horizontal position in pixels." },
            y = { type = "number", desc = "Vertical position in pixels." },
            size = { type = "number", desc = "Text size." },
            color = { type = "hex", desc = "Text color as a hex string." },
        },
    },

    -- config/misc.lua
    sens_change = {
        file = "config/misc.lua",
        type = "table",
        desc = "Mouse sensitivity per resolution mode.",
        fields = {
            enabled = { type = "boolean", desc = "Change sensitivity when the resolution changes." },
            normal = { type = "number", desc = "Sensitivity for thin, wide, tall, and F3 modes." },
            eye_zoom = { type = "number", desc = "Sensitivity for eye zoom." },
        },
    },
    enable_resize_animations = {
        file = "config/misc.lua",
        type = "boolean",
        desc = "Write ~/.resetti_state and sleep 17 ms during resolution changes.",
    },
    autostart_ninbot = {
        file = "config/misc.lua",
        type = "boolean",
        desc = "Start Ninjabrain Bot on load.",
    },
    autostart_paceman = {
        file = "config/misc.lua",
        type = "boolean",
        desc = "Start Paceman on load.",
    },
}

-- Keys accepted by the code but not present in the default config files.
schema.optional_keys = {
    reload_mirrors_key = {
        file = "main.lua",
        type = "keybind",
        desc = "Keybind that reloads config/mirrors.lua and the mirror, shader, and overlay modules. Default is Ctrl-Shift-R.",
    },
}

-- Fields allowed in each entry of cfg.custom.
schema.mirror_fields = {
    enabled = {
        type = "boolean",
        desc = "Set to false to skip this mirror.",
    },
    res = {
        type = "res",
        desc = "Source resolution: a name from thin, tall, eye_zoom, wide, f3; a { width, height } pair; or a list of them. Missing means cfg.resolution.",
    },
    src = {
        type = "table",
        desc = "Source rectangle in the source resolution.",
        fields = {
            x = { type = "number", required = true, desc = "Left edge in pixels." },
            y = { type = "number", required = true, desc = "Top edge in pixels." },
            w = { type = "number", required = true, desc = "Width in pixels." },
            h = { type = "number", required = true, desc = "Height in pixels." },
        },
    },
    dst = {
        type = "table",
        desc = "Destination rectangle on screen.",
        fields = {
            x = { type = "number", required = true, desc = "Left edge in pixels." },
            y = { type = "number", required = true, desc = "Top edge in pixels." },
            w = { type = "number", desc = "Width in pixels. Required when scale is missing." },
            h = { type = "number", desc = "Height in pixels. Required when scale is missing." },
            scale = { type = "number", desc = "Scale factor applied to src width and height when w or h is missing." },
        },
    },
    depth = {
        type = "number",
        desc = "Draw depth passed to res_mirror. Default is 2.",
    },
    shader = {
        type = "shader_ref",
        desc = "Built-in shader name or a shader table described by the shader fields below.",
    },
    color_key = {
        type = "string",
        desc = "Color key passed to res_mirror.",
    },
}

-- Fields allowed in mirror shader tables. applies_to limits a field to one
-- shader type; absent means both types.
schema.shader_fields = {
    type = {
        type = "enum",
        values = { "text", "color_filter" },
        required = true,
        desc = "Shader kind. text registers a text_styled_N shader; color_filter registers a color_filter_N shader.",
    },
    color = {
        type = "hex",
        desc = "Output text color as a hex string.",
    },
    color_filter = {
        type = "hex",
        applies_to = { "color_filter" },
        desc = "Source color to match before recoloring. Defaults to color or #ffffff.",
    },
    text_background = {
        type = "table",
        desc = "Background drawn behind text.",
        fields = {
            type = {
                type = "enum",
                values = { "none", "shadow", "stroke" },
                desc = "Background style: none, shadow, or stroke outline.",
            },
            color = {
                type = "hex",
                desc = "Background color as a hex string. Default is #000000.",
            },
            size = {
                type = "number",
                desc = "Stroke width or shadow offset in pixels, clamped to 1 through 4. Default is 1.",
            },
            source_color = {
                type = "boolean",
                desc = "Darken the source text color instead of using the background color.",
            },
            darken = {
                type = "number",
                desc = "Darkening factor when source_color is true. Default is 0.25.",
            },
        },
    },
    threshold = {
        type = "number",
        desc = "Color match tolerance. Default is 0.01 for color_filter and 0.005 for text.",
    },
    source_color = {
        type = "boolean",
        desc = "Keep the original text color instead of replacing it with color.",
    },
    line_h = {
        type = "number",
        desc = "Line height in pixels for the color_filter shader. Accepted by text shaders but currently unused there. Default is 16.0.",
    },
    compact = {
        type = "boolean",
        applies_to = { "text" },
        desc = "Accepted by text shaders but currently unused.",
    },
    target_colors = {
        type = "hex_list",
        applies_to = { "text" },
        desc = "Colors treated as text. Defaults to #DDDDDD, #E96D4D, and #45CB65.",
    },
}

-- Top-level keys that are allowed to have no cfg.<key> reference in code.
schema.dead_key_allowlist = {}

return schema
