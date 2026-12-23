-- ==== WAYWALL ====
local waywall = require("waywall")
local helpers = require("waywall.helpers")

-- ==== RESOURCES ====
local waywall_config_path = os.getenv("HOME") .. "/.config/waywall/"
local paths = {
    config_dir = waywall_config_path,
    bg = waywall_config_path .. "resources/background.png",
    tall_overlay = waywall_config_path .. "resources/overlay_tall.png",
    thin_overlay = waywall_config_path .. "resources/overlay_thin.png",
    wide_overlay = waywall_config_path .. "resources/overlay_wide.png",
    pacem = waywall_config_path .. "resources/paceman-tracker-0.7.2.jar",
    nb = waywall_config_path .. "resources/Ninjabrain-Bot-1.5.2.jar",
    overlay = waywall_config_path .. "resources/measuring_overlay.png",
    stretched_overlay = waywall_config_path .. "resources/stretched_overlay.png",
}

-- ==== INITS ====
local debug_text = "Press Shift + I to show keybinds.\n\n" ..
    "Look at the Github's README for a guide to config.\n\n" ..
    "disable this message by setting\n" ..
    "\'debug_text\' to false in ~/.config/waywall/init.lua\n"

-- ==== CONFIG TABLE ====

-- Shared remaps status file read by scripts/f3_release_listener.py.
-- Written atomically (temp file + rename) after every toggle and on load.
local function write_remaps_state(active)
    local dir = os.getenv("HOME") .. "/.cache/waywall"
    os.execute('mkdir -p "' .. dir .. '"')
    local path = dir .. "/remaps-state"
    local tmp = path .. ".tmp"
    local f = io.open(tmp, "w")
    if not f then
        print("Failed to open remaps state file: " .. tmp)
        return false
    end
    f:write(active and "on\n" or "off\n")
    f:close()
    local ok, err = os.rename(tmp, path)
    if not ok then
        print("Failed to write remaps state file: " .. tostring(err))
        os.remove(tmp)
        return false
    end
    return true
end

return function(cfg, remaps)
    -- shared state: hidup hanya di orkestrator, di-inject via deps
    local state = {
        remaps_active = true,
        thin_active = false,
        rebind_text = nil,
        paceman_text = nil,
        keybinds_text = nil,
        debug_text1 = nil,
        debug_text2 = nil,
        debug_text3 = nil,
        debug_text4 = nil,
    }

    local config = {
        input = {
            layout = (cfg.xkb_config.enabled and cfg.xkb_config.layout) or nil,
            rules = (cfg.xkb_config.enabled and cfg.xkb_config.rules) or nil,
            variant = (cfg.xkb_config.enabled and cfg.xkb_config.variant) or nil,
            options = (cfg.xkb_config.enabled and cfg.xkb_config.options) or nil,

            repeat_rate = 40,
            repeat_delay = 300,
            remaps = remaps,
            sensitivity = (cfg.sens_change.enabled and cfg.sens_change.normal) or 1.0,
            confine_pointer = false,
        },
        theme = {
            background = cfg.bg_col,
            background_png = cfg.toggle_bg_picture and paths.bg or nil,
            ninb_anchor = cfg.ninbot_anchor,
            ninb_opacity = cfg.ninbot_opacity,
        },
        experimental = {
            debug = false,
            jit = false,
            tearing = false,
        },
        window = {
            fullscreen_width = cfg.resolution[1],
            fullscreen_height = cfg.resolution[2],
        }
    }

    local deps = {
        waywall = waywall,
        helpers = helpers,
        cfg = cfg,
        remaps = remaps,
        paths = paths,
        state = state,
        config = config,
        write_remaps_state = write_remaps_state,
    }

    -- ==== MODULES ====
    deps.tools = require("modules.tools")(cfg, deps)
    deps.shaders = require("modules.shaders")(cfg, deps)
    deps.mirrors = require("modules.mirrors")(cfg, deps)
    deps.overlays = require("modules.overlays")(cfg, deps)
    deps.resolutions = require("modules.resolutions")(cfg, deps)

    deps.reload_mirrors = function()
        if deps.overlays and type(deps.overlays.cleanup) == "function" then
            deps.overlays.cleanup()
        end
        if deps.mirrors and type(deps.mirrors.cleanup) == "function" then
            deps.mirrors.cleanup()
        end

        package.loaded["config.mirrors"] = nil
        package.loaded["modules.shaders"] = nil
        package.loaded["modules.mirrors"] = nil
        package.loaded["modules.overlays"] = nil

        local ok_cfg, new_mirrors_cfg = pcall(require, "config.mirrors")
        if ok_cfg and type(new_mirrors_cfg) == "table" then
            for k, v in pairs(new_mirrors_cfg) do
                cfg[k] = v
            end
        end

        local ok_shaders, shaders_fn = pcall(require, "modules.shaders")
        if ok_shaders and type(shaders_fn) == "function" then
            deps.shaders = shaders_fn(cfg, deps)
        end

        local ok_mod, mod_fn = pcall(require, "modules.mirrors")
        if ok_mod and type(mod_fn) == "function" then
            deps.mirrors = mod_fn(cfg, deps)
        end

        local ok_overlays, overlays_fn = pcall(require, "modules.overlays")
        if ok_overlays and type(overlays_fn) == "function" then
            deps.overlays = overlays_fn(cfg, deps)
        end
    end

    config = require("modules.actions")(cfg, deps)
    config.actions = config.actions or {}
    local reload_key = cfg.reload_mirrors_key or "Ctrl-Shift-R"
    if not config.actions[reload_key] then
        config.actions[reload_key] = deps.reload_mirrors
    end

    -- ==== AUTOSTART & EVENTS ====
    waywall.listen("state", function()
        local ok, st = pcall(waywall.state)
        if not ok or type(st) ~= "table" then
            return
        end
        if st.screen ~= "inworld" then
            deps.resolutions.reset_f3()
        end
    end)

    waywall.listen("load", function()
        if cfg.debug_text then
            state.debug_text1 = waywall.text(debug_text,
                { x = 10, y = 10, color = "#FFFF00", size = 3 })
            state.debug_text2 = waywall.text(debug_text,
                { x = 11, y = 11, color = "#FFFF00", size = 3 })
            state.debug_text3 = waywall.text(debug_text,
                { x = 13, y = 13, color = "#000000", size = 3 })
            state.debug_text4 = waywall.text(debug_text,
                { x = 14, y = 14, color = "#000000", size = 3 })
        end

        if cfg.autostart_paceman and not deps.tools.is_pacem_running() then
            waywall.exec("java -jar " .. paths.pacem .. " --nogui")
        end

        -- Write remaps status before starting the listener so it never reads
        -- a stale value from an earlier session.
        write_remaps_state(state.remaps_active)
        waywall.exec("python3 " .. os.getenv("HOME") .. "/.config/waywall/scripts/f3_release_listener.py")

        if cfg.autostart_ninbot then
            waywall.sleep(1000)
            config.actions[cfg.toggle_ninbot_key]()
        end
    end)

    require("extras")(config)

    return config
end
