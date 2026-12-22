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
		difficulty_value = {
			enabled = true,
			res = "f3",
			src = { x = 336, y = 691, w = 20, h = 30 },
			dst = { x = 938, y = 868, scale = 2 },
			depth = 2,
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

		mob_spawner_value = {
			enabled = true,
			res = "f3",
			src = { x = 1828, y = 860, w = 25, h = 31 },
			dst = { x = 1650, y = 720, scale = 8 },
			depth = 2,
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

		pie_chart_directory = {
			enabled = true,
			res = "f3",
			src = { x = 1590, y = 860, w = 108, h = 72 },
			dst = { x = 1000, y = 704, scale = 3 },
			depth = 2,
			shader = {
				type = "text",
				source_color = true,
        compact = true,
        line_h = 9.0,
        target_colors = {
          "#C2CCC2",
          "#6543CA",
          "#63CCC2",
          "#E145C2",
          "#C4C46D",
          "#45CC65",
          "#E96D4D",
        },
				text_background = {
					type = "shadow",
					source_color = true,
				},
			},
		},
	},
}
