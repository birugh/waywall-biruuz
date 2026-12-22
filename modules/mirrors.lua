-- ==== MIRRORS ====
return function(cfg, deps)
    local helpers = deps.helpers
    local tools = deps.tools
    local paths = deps.paths
    local cancels = {}

    local function add_mirror(opts, w, h)
        local cancel = helpers.res_mirror(opts, w, h)
        if type(cancel) == "function" then
            table.insert(cancels, cancel)
        end
        return cancel
    end

    local function add_image(path, opts, w, h)
        local cancel = helpers.res_image(path, opts, w, h)
        if type(cancel) == "function" then
            table.insert(cancels, cancel)
        end
        return cancel
    end

    local function cleanup()
        for i = #cancels, 1, -1 do
            cancels[i]()
            cancels[i] = nil
        end
    end

    -- colors
    if cfg.use_shaders then
        local shader_colors = {
            text_color = cfg.text_col,
            pie1_color = cfg.pie_chart_1,
            pie2_color = cfg.pie_chart_2,
            pie3_color = cfg.pie_chart_3,
        }

        local compiled_colors = tools.compile_colors(shader_colors)
        local general_vertex = tools.read_file("shaders/general.vert")
        local color_filter_vert = tools.read_file("shaders/color_filter.vert")
        local color_filter_frag = tools.read_file("shaders/color_filter.frag")
        local text_styled_frag = tools.read_file("shaders/text_styled.frag")
        local color_filter_idx = 0
        local text_styled_idx = 0

        deps.config.shaders = {
            ["text"] = {
                vertex   = general_vertex,
                fragment = compiled_colors .. tools.read_file("shaders/text.frag"),
            },
            ["pie_chart"] = {
                vertex   = general_vertex,
                fragment = compiled_colors .. tools.read_file("shaders/pie_chart.frag"),
            },
            ["percentages"] = {
                vertex   = general_vertex,
                fragment = compiled_colors .. tools.read_file("shaders/percentages.frag"),
            },
        }

        local function register_color_filter(spec, src)
            color_filter_idx = color_filter_idx + 1
            local name = "color_filter_" .. color_filter_idx

            local bg = spec.text_background
            local bg_type = bg and bg.type or "none"
            local bg_mode = 0
            if bg_type == "shadow" then
                bg_mode = 1
            elseif bg_type == "stroke" then
                bg_mode = 2
            end

            local bg_hex = (bg and bg.color) or "#000000"
            local bg_size = math.max(1, math.min(4, math.floor((bg and bg.size) or 1)))
            local bg_source_color = (bg and bg.source_color) and 1 or 0
            local bg_darken = (bg and bg.darken) or 0.25
            local target_hex = spec.color_filter or spec.color or "#ffffff"
            local out_hex = spec.color or target_hex
            local line_h = spec.line_h or 16.0
            local threshold = spec.threshold or 0.01
            local source_color = spec.source_color and 1 or 0

            local header = tools.compile_colors({
                target_color = target_hex,
                out_color = out_hex,
                bg_color = bg_hex,
            }) .. string.format(
                "const int bg_mode = %d;\n"
                .. "const int bg_size = %d;\n"
                .. "const int bg_source_color = %d;\n"
                .. "const float bg_darken = %.4f;\n"
                .. "const int source_color = %d;\n"
                .. "const float src_x = %.1f;\n"
                .. "const float src_y = %.1f;\n"
                .. "const float src_w = %.1f;\n"
                .. "const float src_h = %.1f;\n"
                .. "const float line_h = %.1f;\n"
                .. "const float threshold = %.4f;\n\n",
                bg_mode, bg_size, bg_source_color, bg_darken, source_color,
                src.x, src.y, src.w, src.h,
                line_h, threshold
            )

            deps.config.shaders[name] = {
                vertex = header .. color_filter_vert,
                fragment = header .. color_filter_frag,
            }
            return name
        end

        deps.register_color_filter = register_color_filter

        local function register_text_styled(spec)
            text_styled_idx = text_styled_idx + 1
            local name = "text_styled_" .. text_styled_idx

            local bg = spec.text_background
            local bg_type = bg and bg.type or "none"
            local bg_mode = 0
            if bg_type == "shadow" then
                bg_mode = 1
            elseif bg_type == "stroke" then
                bg_mode = 2
            end

            local bg_hex = (bg and bg.color) or "#000000"
            local bg_size = math.max(1, math.min(4, math.floor((bg and bg.size) or 1)))
            local bg_source_color = (bg and bg.source_color) and 1 or 0
            local bg_darken = (bg and bg.darken) or 0.25
            local out_hex = spec.color or cfg.text_col or "#ffffff"
            local threshold = spec.threshold or 0.005
            local source_color = spec.source_color and 1 or 0

            local color_map = {
                out_color = out_hex,
                bg_color = bg_hex,
            }

            local target_list = spec.target_colors
            local target_checks = {}
            if type(target_list) == "table" and #target_list > 0 then
                for i, hex in ipairs(target_list) do
                    local key = "target_color_" .. i
                    color_map[key] = hex
                    table.insert(target_checks, string.format("is_match(c, %s.rgb)", key))
                end
            else
                color_map.target_color_1 = "#DDDDDD" -- ecounter
                color_map.target_color_2 = "#E96D4D" -- blockentities
                color_map.target_color_3 = "#45CB65" -- unspecified
                target_checks = {
                    "is_match(c, target_color_1.rgb)",
                    "is_match(c, target_color_2.rgb)",
                    "is_match(c, target_color_3.rgb)",
                }
            end

            local target_fn = "bool is_target_color(vec3 c) {\n"
                .. "    return " .. table.concat(target_checks, " || ") .. ";\n"
                .. "}\n\n"

            local header = tools.compile_colors(color_map) .. string.format(
                "const int bg_mode = %d;\n"
                .. "const int bg_size = %d;\n"
                .. "const int bg_source_color = %d;\n"
                .. "const float bg_darken = %.4f;\n"
                .. "const int source_color = %d;\n"
                .. "const float threshold = %.4f;\n\n",
                bg_mode, bg_size, bg_source_color, bg_darken, source_color, threshold
            ) .. "bool is_match(vec3 c, vec3 target) {\n"
              .. "    return all(lessThan(abs(c - target), vec3(threshold)));\n"
              .. "}\n\n"
              .. target_fn

            deps.config.shaders[name] = {
                vertex = general_vertex,
                fragment = header .. text_styled_frag,
            }
            return name
        end

        deps.register_text_styled = register_text_styled
    end

    -- ==== CUSTOM MIRRORS ====
    local res_aliases = {
        thin = cfg.thin_res,
        tall = cfg.tall_res,
        eye_zoom = cfg.eye_zoom_res,
        wide = cfg.wide_res,
        f3 = cfg.f3_res,
    }
    local function resolve_res_list(res_cfg)
        if not res_cfg then
            return { cfg.resolution }
        end
        if type(res_cfg) == "string" then
            return { res_aliases[res_cfg] or cfg.resolution }
        end
        if type(res_cfg) == "table" and type(res_cfg[1]) == "number" then
            return { res_cfg }
        end
        local list = {}
        for _, r in ipairs(res_cfg) do
            if type(r) == "string" and res_aliases[r] then
                table.insert(list, res_aliases[r])
            elseif type(r) == "table" and type(r[1]) == "number" then
                table.insert(list, r)
            end
        end
        return list
    end

    for _, m in pairs(cfg.custom or {}) do
        if type(m) == "table" and m.enabled ~= false and m.src and m.dst then
            local dst = {
                x = m.dst.x,
                y = m.dst.y,
                w = m.dst.w or (m.dst.scale and m.src.w * m.dst.scale),
                h = m.dst.h or (m.dst.scale and m.src.h * m.dst.scale),
            }
            local shader_name = m.shader
            local src = m.src
            if type(m.shader) == "table" then
                local bg = m.shader.text_background
                local bg_type = bg and bg.type or "none"
                local bg_size = math.max(1, math.min(4, math.floor((bg and bg.size) or 1)))
                local pad_l, pad_r, pad_t, pad_b = 0, 0, 0, 0
                if bg_type == "stroke" then
                    pad_l, pad_r, pad_t, pad_b = bg_size, bg_size, bg_size, bg_size
                elseif bg_type == "shadow" then
                    pad_r, pad_b = bg_size, bg_size
                end

                if pad_l + pad_r + pad_t + pad_b > 0 then
                    local sx = dst.w / m.src.w
                    local sy = dst.h / m.src.h
                    src = {
                        x = m.src.x - pad_l,
                        y = m.src.y - pad_t,
                        w = m.src.w + pad_l + pad_r,
                        h = m.src.h + pad_t + pad_b,
                    }
                    dst = {
                        x = dst.x - pad_l * sx,
                        y = dst.y - pad_t * sy,
                        w = dst.w + (pad_l + pad_r) * sx,
                        h = dst.h + (pad_t + pad_b) * sy,
                    }
                end

                if m.shader.type == "color_filter" and deps.register_color_filter then
                    shader_name = deps.register_color_filter(m.shader, m.src)
                elseif m.shader.type == "text" and deps.register_text_styled then
                    shader_name = deps.register_text_styled(m.shader)
                else
                    shader_name = nil
                end
            end
            for _, target_res in ipairs(resolve_res_list(m.res)) do
                add_mirror(
                    {
                        src = src,
                        dst = dst,
                        depth = m.depth or 2,
                        color_key = m.color_key,
                        shader = shader_name,
                    },
                    target_res[1], target_res[2]
                )
            end
        end
    end

    -- ==== IMAGES ====
    local mw_res = cfg.eye_zoom_res or cfg.tall_res
    local mw_dst = (cfg.custom and cfg.custom.measuring_window and cfg.custom.measuring_window.dst)
        or { x = 30, y = 340, w = 700, h = 400 }

    add_image(
        cfg.stretched_measure and paths.stretched_overlay or paths.overlay,
        {
            dst = mw_dst,
            depth = 3,
        },
        mw_res[1], mw_res[2]
    )
    add_image(
        paths.tall_overlay,
        {
            dst = { x = 0, y = 0, w = cfg.resolution[1], h = cfg.resolution[2] },
            depth = 1,
        },
        mw_res[1], mw_res[2]
    )
    add_image(
        paths.wide_overlay,
        {
            dst = { x = 0, y = 0, w = cfg.resolution[1], h = cfg.resolution[2] },
            depth = 1,
        },
        cfg.wide_res[1], cfg.wide_res[2]
    )
    add_image(
        paths.thin_overlay,
        {
            dst = { x = 0, y = 0, w = cfg.resolution[1], h = cfg.resolution[2] },
            depth = 1,
        },
        cfg.thin_res[1], cfg.thin_res[2]
    )

    return {
        cleanup = cleanup,
    }
end
