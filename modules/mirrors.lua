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
            for _, target_res in ipairs(resolve_res_list(m.res)) do
                add_mirror(
                    {
                        src = m.src,
                        dst = dst,
                        depth = m.depth or 2,
                        color_key = m.color_key,
                        shader = m.shader,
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
