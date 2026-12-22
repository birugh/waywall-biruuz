-- ==== RESIZING STATES ====
return function(cfg, deps)
    local waywall = deps.waywall
    local helpers = deps.helpers
    local tools = deps.tools
    local state = deps.state

    local thin_enable = function()
        state.thin_active = true
        if cfg.sens_change.enabled then
            tools.set_sens(cfg.sens_change.normal)
        end
    end
    local eye_zoom_enable = function()
        if cfg.sens_change.enabled then
            tools.set_sens(cfg.sens_change.eye_zoom)
        end
        state.thin_active = false
    end
    local tall_enable = function()
        if cfg.sens_change.enabled then
            tools.set_sens(cfg.sens_change.normal)
        end
        state.thin_active = false
    end
    local wide_enable = function()
        if cfg.sens_change.enabled then
            tools.set_sens(cfg.sens_change.normal)
        end
        state.thin_active = false
    end
    local f3_enable = function()
        if cfg.sens_change.enabled then
            tools.set_sens(cfg.sens_change.normal)
        end
        state.thin_active = false
    end
    local res_disable = function()
        if cfg.sens_change.enabled then
            tools.set_sens(cfg.sens_change.normal)
        end
        state.thin_active = false
    end

    -- ==== RESOLUTIONS ====
    state.f3_active = state.f3_active or false
    local other_res = { cfg.thin_res, cfg.tall_res, cfg.wide_res, cfg.eye_zoom_res }
    local function is_other_res(w, h)
        for _, r in ipairs(other_res) do
            if w == r[1] and h == r[2] then
                return true
            end
        end
        return false
    end

    local make_res = function(width, height, enable, disable)
        return function()
            local active_width, active_height = waywall.active_res()

            if active_width == width and active_height == height then
                if state.f3_active then
                    if cfg.enable_resize_animations then
                        os.execute(string.format('echo "%dx%d" > ~/.resetti_state', cfg.f3_res[1], cfg.f3_res[2]))
                        waywall.sleep(17)
                    end
                    waywall.set_resolution(cfg.f3_res[1], cfg.f3_res[2])
                    f3_enable()
                else
                    if cfg.enable_resize_animations then
                        os.execute('echo "0x0" > ~/.resetti_state')
                        waywall.sleep(17)
                    end
                    waywall.set_resolution(0, 0)
                    disable()
                end
            else
                if cfg.enable_resize_animations then
                    os.execute(string.format('echo "%dx%d" > ~/.resetti_state', width, height))
                    waywall.sleep(17)
                end
                waywall.set_resolution(width, height)
                enable()
            end
        end
    end

    local f3_res = function()
        local active_w, active_h = waywall.active_res()

        state.f3_active = not state.f3_active

        if is_other_res(active_w, active_h) then
            return false
        end

        if state.f3_active then
            if cfg.enable_resize_animations then
                os.execute(string.format('echo "%dx%d" > ~/.resetti_state', cfg.f3_res[1], cfg.f3_res[2]))
                waywall.sleep(17)
            end
            waywall.set_resolution(cfg.f3_res[1], cfg.f3_res[2])
            f3_enable()
        else
            if cfg.enable_resize_animations then
                os.execute('echo "0x0" > ~/.resetti_state')
                waywall.sleep(17)
            end
            waywall.set_resolution(0, 0)
            res_disable()
        end

        return false
    end

    local reset_f3 = function()
        if not state.f3_active then
            return false
        end
        state.f3_active = false
        local active_w, active_h = waywall.active_res()
        if active_w == cfg.f3_res[1] and active_h == cfg.f3_res[2] then
            if cfg.enable_resize_animations then
                os.execute('echo "0x0" > ~/.resetti_state')
                waywall.sleep(17)
            end
            waywall.set_resolution(0, 0)
            res_disable()
        end
        return false
    end

    local resolutions = {
        thin = make_res(cfg.thin_res[1], cfg.thin_res[2], thin_enable, res_disable),
        eye_zoom = make_res(cfg.eye_zoom_res[1], cfg.eye_zoom_res[2], eye_zoom_enable, res_disable),
        tall = make_res(cfg.tall_res[1], cfg.tall_res[2], tall_enable, res_disable),
        wide = make_res(cfg.wide_res[1], cfg.wide_res[2], wide_enable, res_disable),
        f3 = f3_res,
    }

    local function chat_mode_helper(body)
        return function()
            if not state.remaps_active then
                return false
            end
            return body()
        end
    end

    local function resize_helper(mode, run, ingame_only)
        local resize = function()
            if mode.f3_safe and waywall.get_key("F3") then
                return false
            end
            local res = run()
            if mode.passthrough then
                return false
            end
            return res
        end

        if ingame_only then
            return helpers.ingame_only(resize)
        end

        return resize
    end

    return {
        resolutions = resolutions,
        chat_mode_helper = chat_mode_helper,
        resize_helper = resize_helper,
        reset_f3 = reset_f3,
    }
end
