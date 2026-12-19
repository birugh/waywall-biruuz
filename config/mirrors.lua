-- ==== MIRRORS ====
return {
    percentages_match_text = false,
    stretched_measure = false,
    use_shaders = true,

    custom = {
        -- secondary pie chart percentage
        {
            enabled = true,
            res = "thin",
            src = { x = 304, y = 860, w = 20, h = 24 },
            dst = { x = 800, y = 532, w = 80, h = 96 },
            depth = 2,
        },
        -- f3 e-count
        {
            enabled = true,
            res = { "thin", "tall" },
            src = { x = 14, y = 38, w = 29, h = 7 },
            dst = { x = 1004, y = 600, w = 116, h = 28 },
            depth = 2,
        },
        -- f3 c-count
        {
            enabled = true,
            res = { "thin", "tall" },
            src = { x = 14, y = 29, w = 41, h = 7 },
            dst = { x = 956, y = 560, w = 164, h = 28 },
            depth = 2,
        },

        tall_pie = {
            enabled = true,
            res = "tall",
            src = { x = 22, y = 15952, w = 384, h = 264 },
            dst = { x = 768, y = 650, w = 384, h = 264 },
            depth = 2,
        },

        thin_percent = {
            enabled = true,
            res = "thin",
        src = { x = 248, y = 860, w = 12, h = 24 },
        dst = { x = 1000, y = 700, w = 60, h = 120 },
            depth = 3,
        },

        tall_percent = {
            enabled = true,
            res = "tall",
            src = { x = 292, y = 16162, w = 12, h = 24 },
            dst = { x = 1000, y = 700, w = 60, h = 120 },
            depth = 3,
        },

        -- secondary pie chart percentage
        {
            enabled = true,
            res = "tall",
            src = { x = 348, y = 16162, w = 20, h = 24 },
            dst = { x = 800, y = 532, w = 80, h = 96 },
            depth = 2,
        },

        measuring_window = {
            enabled = true,
            res = "eye_zoom",
            src = { x = 162, y = 7902, w = 60, h = 580 },
            dst = { x = 30, y = 340, w = 700, h = 400 },
            depth = 2,
        },

        -- f3 mirror (default resolution, 1 mirror bebas)
        f3_e_count = {
            enabled = true,
            res = "f3",
            src = { x = 336, y = 692, w = 20, h = 28 },
            dst = { x = 928, y = 840, scale = 3 },
            depth = 2,
            shader = "text",
        },
    },
}
