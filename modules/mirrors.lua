-- ==== MIRRORS ====
return function(cfg, deps)
    local helpers = deps.helpers
    local cancels = {}

    local function add_mirror(opts, w, h)
        local cancel = helpers.res_mirror(opts, w, h)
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

    return {
        cleanup = cleanup,
    }
end
