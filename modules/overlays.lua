-- ==== OVERLAYS ====
return function(cfg, deps)
    local helpers = deps.helpers
    local paths = deps.paths
    local cancels = {}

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
