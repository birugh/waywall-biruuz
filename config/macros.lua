-- ==== MACROS ====
return {
    -- resolution changes
    thin = { key = "Shift-F5", f3_safe = false, ingame_only = true },
    wide = { key = "Shift-F6", f3_safe = true, ingame_only = true },
    eye_zoom = { key = "Shift-F7", f3_safe = false, ingame_only = false },
    tall = { key = "Shift-F10", f3_safe = false, ingame_only = false },
    f3 = { key = "*-F24", f3_safe = false, ingame_only = true, passthrough = false },

    -- startup actions
    toggle_fullscreen_key = "Shift-O",
    launch_paceman_key = "Shift-F1",

    -- during game actions
    toggle_ninbot_key = "Shift-F8",
    toggle_remaps_key = "Shift-F9",
}
