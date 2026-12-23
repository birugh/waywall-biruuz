-- ==== TESTS: smoke test dengan waywall API di-stub ====
-- Jalankan: luajit tests/run.lua (dari root waywall/)
-- Mencakup semua file yang ditulis: config/*, modules/*, main.lua, init.lua.
-- remaps.lua & extras.lua cukup syntax check (T-13.4).

local root = (arg and arg[0] and arg[0]:match("^(.*)[/\\][^/\\]+$") and (arg[0]:match("^(.*)[/\\][^/\\]+$") .. "/../")) or (os.getenv("HOME") .. "/.config/waywall/")

local passed, failed = 0, 0
local function ok(cond, msg)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAIL: " .. msg)
    end
end

-- ==== 1. STUB waywall + helpers (record calls) ====
local calls = {}
local function record(name, ...)
    calls[#calls + 1] = { name = name, args = { ... } }
    return calls[#calls]
end

local current_res = { 0, 0 }
local current_state = { screen = "title" }
local listeners = {}
local waywall = {
    listen = function(ev, fn)
        record("listen", ev, fn)
        listeners[ev] = listeners[ev] or {}
        listeners[ev][#listeners[ev] + 1] = fn
    end,
    state = function() return current_state end,
    text = function(content, opts)
        record("text", content, opts)
        return { close = function() end }
    end,
    set_resolution = function(w, h)
        record("set_resolution", w, h)
        current_res = { w, h }
    end,
    active_res = function()
        record("active_res")
        return current_res[1], current_res[2]
    end,
    exec = function(cmd) record("exec", cmd) end,
    set_sensitivity = function(v) record("set_sensitivity", v) end,
    set_raw_sensitivity = function(v) record("set_raw_sensitivity", v) end,
    show_floating = function(v) record("show_floating", v) end,
    toggle_fullscreen = function() record("toggle_fullscreen") end,
    get_key = function(k) record("get_key", k); return false end,
    set_remaps = function(r) record("set_remaps", r) end,
    set_keymap = function(k) record("set_keymap", k) end,
    sleep = function(ms) record("sleep", ms) end,
}
package.loaded.waywall = waywall
package.loaded["waywall.helpers"] = {
    res_mirror = function(opts, w, h)
        record("res_mirror", opts, w, h)
        return function() record("cancel_mirror") end
    end,
    res_image = function(path, opts, w, h)
        record("res_image", path, opts, w, h)
        return function() record("cancel_image") end
    end,
    ingame_only = function(f) record("ingame_only", f); return f end,
    toggle_floating = function() record("toggle_floating") end,
}

-- ==== 2. cfg dibangun dari require config/* ASLI ====
local cfg = {}
for _, part in ipairs({
    require("config.looks"),
    require("config.mirrors"),
    require("config.macros"),
    require("config.keyboard"),
    require("config.misc"),
}) do
    for k, v in pairs(part) do cfg[k] = v end
end

-- ==== 3. load main ====
local remaps_fixture = {}
local config = require("main")(cfg, remaps_fixture)
assert(type(config) == "table", "main() harus return config table")

-- ==== 4. STRUKTUR ====
-- 4a. semua key cfg ekspektasi (dari init.lua asli) ada di gabungan
local expected_keys = {
    "debug_text", "resolution", "bg_col", "toggle_bg_picture", "text_col",
    "pie_chart_1", "pie_chart_2", "pie_chart_3", "ninbot_anchor", "ninbot_opacity",
    "thin_res", "wide_res", "tall_res", "eye_zoom_res", "f3_res",
    "custom",
    "stretched_measure", "use_shaders", "thin", "wide", "eye_zoom", "tall", "f3",
    "toggle_fullscreen_key", "launch_paceman_key", "toggle_ninbot_key", "toggle_remaps_key",
    "xkb_config", "remaps_text_config", "sens_change", "enable_resize_animations",
    "autostart_ninbot", "autostart_paceman",
}
local missing = {}
for _, k in ipairs(expected_keys) do
    if cfg[k] == nil then missing[#missing + 1] = k end
end
ok(#missing == 0, "cfg key hilang: " .. table.concat(missing, ", "))

-- 4b. config.input / theme / window
ok(config.input ~= nil, "config.input ada")
ok(config.input.remaps == remaps_fixture, "config.input.remaps = remaps")
ok(config.input.sensitivity == cfg.sens_change.normal, "config.input.sensitivity")
ok(config.input.layout == nil, "config.input.layout nil (xkb disabled)")
ok(config.input.repeat_rate == 40, "config.input.repeat_rate")
ok(config.theme ~= nil, "config.theme ada")
ok(config.theme.background == cfg.bg_col, "config.theme.background")
ok((config.theme.background_png ~= nil) == cfg.toggle_bg_picture, "config.theme.background_png matches toggle_bg_picture")
ok(config.theme.ninb_anchor == cfg.ninbot_anchor, "config.theme.ninb_anchor")
ok(config.theme.ninb_opacity == cfg.ninbot_opacity, "config.theme.ninb_opacity")
ok(config.window ~= nil, "config.window ada")
ok(config.window.fullscreen_width == cfg.resolution[1], "config.window.width")
ok(config.window.fullscreen_height == cfg.resolution[2], "config.window.height")
ok(config.experimental ~= nil, "config.experimental ada")

-- 4c. config.actions punya semua keybind
local expected_actions = {
    cfg.thin.key, cfg.wide.key, cfg.eye_zoom.key, cfg.tall.key, cfg.f3.key,
    cfg.toggle_fullscreen_key, cfg.launch_paceman_key,
    cfg.toggle_ninbot_key, cfg.toggle_remaps_key, "Shift-I",
    cfg.reload_mirrors_key or "Ctrl-Shift-R",
}
local action_missing = {}
for _, k in ipairs(expected_actions) do
    if type(config.actions[k]) ~= "function" then action_missing[#action_missing + 1] = tostring(k) end
end
ok(#action_missing == 0, "action hilang: " .. table.concat(action_missing, ", "))

-- ==== 5. RESOLUSI (T-13.2) ====
local sens_rec = {}
waywall.set_sensitivity = function(v) sens_rec[#sens_rec + 1] = v end
waywall.set_raw_sensitivity = function(v) sens_rec[#sens_rec + 1] = v end

-- thin: active (0,0) -> set 340x1080 + sens normal
current_res = { 0, 0 }
config.actions[cfg.thin.key]()
ok(current_res[1] == 340 and current_res[2] == 1080, "thin -> 340x1080 (got " .. current_res[1] .. "x" .. current_res[2] .. ")")
ok(sens_rec[#sens_rec] == cfg.sens_change.normal, "thin -> sens normal")
-- thin lagi: aktif -> reset 0x0
config.actions[cfg.thin.key]()
ok(current_res[1] == 0 and current_res[2] == 0, "thin toggle -> 0x0 (got " .. current_res[1] .. "x" .. current_res[2] .. ")")

-- wide: -> 1920x300 + sens normal
current_res = { 0, 0 }
config.actions[cfg.wide.key]()
ok(current_res[1] == 1920 and current_res[2] == 300, "wide -> 1920x300 (got " .. current_res[1] .. "x" .. current_res[2] .. ")")
ok(sens_rec[#sens_rec] == cfg.sens_change.normal, "wide -> sens normal")

-- tall: -> cfg.tall_res + sens normal
current_res = { 0, 0 }
config.actions[cfg.tall.key]()
ok(current_res[1] == cfg.tall_res[1] and current_res[2] == cfg.tall_res[2], "tall -> " .. cfg.tall_res[1] .. "x" .. cfg.tall_res[2] .. " (got " .. current_res[1] .. "x" .. current_res[2] .. ")")
ok(sens_rec[#sens_rec] == cfg.sens_change.normal, "tall -> sens normal")

-- reset f3 saat keluar world: event state non-inworld mereset f3_active + resolusi
current_res = { 0, 0 }
config.actions[cfg.f3.key]()
ok(current_res[1] == cfg.f3_res[1] and current_res[2] == cfg.f3_res[2], "f3 toggle on -> f3_res")
local function fire_state()
    for _, fn in ipairs(listeners.state or {}) do fn() end
end
current_state = { screen = "title" }
fire_state()
ok(current_res[1] == 0 and current_res[2] == 0, "state title -> reset 0x0 (got " .. current_res[1] .. "x" .. current_res[2] .. ")")
config.actions[cfg.f3.key]()
ok(current_res[1] == cfg.f3_res[1] and current_res[2] == cfg.f3_res[2], "f3 after reset -> f3_res (bukan toggle mati)")
current_state = { screen = "inworld", inworld = "unpaused" }
fire_state()
ok(current_res[1] == cfg.f3_res[1] and current_res[2] == cfg.f3_res[2], "state inworld -> tidak reset resolusi")
config.actions[cfg.f3.key]()
ok(current_res[1] == 0 and current_res[2] == 0, "f3_active masih true setelah event inworld (toggle -> 0x0)")

-- ingame_only thin: resize_helper pakai helpers.ingame_only (stub pass-through)
ok(#calls > 0, "ada calls tercatat")

-- ==== 6. MIRRORS (T-13.3) ====
local mirror_count, image_count = 0, 0
for _, c in ipairs(calls) do
    if c.name == "res_mirror" then mirror_count = mirror_count + 1 end
    if c.name == "res_image" then image_count = image_count + 1 end
end
-- Harapan dihitung dari cfg.custom (tiap target resolusi = 1 mirror).
local function res_target_count(res_cfg)
    if res_cfg == nil or type(res_cfg) == "string" then return 1 end
    if type(res_cfg) == "table" and type(res_cfg[1]) == "number" then return 1 end
    return #res_cfg
end
local expected_mirrors = 0
for _, m in pairs(cfg.custom or {}) do
    if type(m) == "table" and m.enabled ~= false and m.src and m.dst then
        expected_mirrors = expected_mirrors + res_target_count(m.res)
    end
end
ok(mirror_count == expected_mirrors, "res_mirror count = " .. expected_mirrors .. " (got " .. mirror_count .. ")")
ok(image_count == 4, "res_image count = 4 (got " .. image_count .. ")")

-- ==== 6b. LIVE RELOAD (T-17) ====
local function canonical_shader(text)
    if type(text) ~= "string" then return text end
    local lines = {}
    local consts = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        if line:match("^const vec4 ") then
            consts[#consts + 1] = line
        else
            lines[#lines + 1] = line
        end
    end
    if #consts == 0 then return text end
    table.sort(consts)
    local out = {}
    local inserted = false
    for _, line in ipairs(lines) do
        out[#out + 1] = line
        if not inserted and line == "precision highp float;" then
            out[#out + 1] = ""
            for _, c in ipairs(consts) do
                out[#out + 1] = c
                out[#out + 1] = ""
            end
            inserted = true
        end
    end
    if not inserted then
        for _, c in ipairs(consts) do
            out[#out + 1] = c
        end
    end
    return table.concat(out, "\n")
end
local function snapshot_shaders(sh)
    local out = {}
    for name, def in pairs(sh or {}) do
        out[name] = {
            vertex = canonical_shader(def.vertex),
            fragment = canonical_shader(def.fragment),
        }
    end
    return out
end
local function deep_equal(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do
        if not deep_equal(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end
local function mirror_image_calls(from)
    local out = {}
    for i = from, #calls do
        local c = calls[i]
        if c.name == "res_mirror" or c.name == "res_image" then
            out[#out + 1] = c
        end
    end
    return out
end
local shaders_before = snapshot_shaders(config.shaders)
ok(shaders_before.color_filter_1 ~= nil, "color_filter_1 ada sebelum reload")
ok(shaders_before.text_styled_1 ~= nil, "text_styled_1 ada sebelum reload")
local calls_before = mirror_image_calls(1)
local reload_key = cfg.reload_mirrors_key or "Ctrl-Shift-R"
local reload_action = config.actions[reload_key]
ok(type(reload_action) == "function", "reload action ada")
local reload_start = #calls + 1
if type(reload_action) == "function" then reload_action() end
local cancel_mirror_after, cancel_image_after = 0, 0
for i = reload_start, #calls do
    local c = calls[i]
    if c.name == "cancel_mirror" then cancel_mirror_after = cancel_mirror_after + 1 end
    if c.name == "cancel_image" then cancel_image_after = cancel_image_after + 1 end
end
ok(cancel_mirror_after == expected_mirrors, "reload menjalankan cancel mirror (" .. cancel_mirror_after .. ")")
ok(cancel_image_after == 4, "reload menjalankan cancel image (" .. cancel_image_after .. ")")
local shaders_after = snapshot_shaders(config.shaders)
local shader_diff = "none"
if not deep_equal(shaders_before, shaders_after) then
    local names = {}
    for name in pairs(shaders_before) do names[#names + 1] = name end
    for name in pairs(shaders_after) do
        if not shaders_before[name] then names[#names + 1] = name end
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local a, b = shaders_before[name], shaders_after[name]
        if not a then
            shader_diff = "extra " .. name
            break
        elseif not b then
            shader_diff = "missing " .. name
            break
        elseif a.vertex ~= b.vertex then
            shader_diff = name .. ".vertex"
            break
        elseif a.fragment ~= b.fragment then
            shader_diff = name .. ".fragment"
            break
        end
    end
end
ok(shader_diff == "none", "definisi dan nama shader sama setelah reload (" .. shader_diff .. ")")
local calls_after = mirror_image_calls(reload_start)
ok(#calls_after == #calls_before, "jumlah panggilan mirror/image sama setelah reload (" .. #calls_after .. " vs " .. #calls_before .. ")")
local same_calls = #calls_after == #calls_before
if same_calls then
    for i = 1, #calls_before do
        if calls_before[i].name ~= calls_after[i].name or not deep_equal(calls_before[i].args, calls_after[i].args) then
            same_calls = false
            break
        end
    end
end
ok(same_calls, "panggilan mirror/image sama setelah reload")

-- ==== 7. SYNTAX CHECK SEMUA .lua (T-13.4) ====
local function syntax_ok(rel)
    local p = io.popen("luajit -bl " .. root .. rel .. " 2>&1")
    local out = p:read("*a")
    local okcode = p:close()
    return okcode == true, out
end
local lua_files = {
    "init.lua", "main.lua", "remaps.lua", "extras.lua",
    "config/looks.lua", "config/mirrors.lua", "config/macros.lua", "config/keyboard.lua", "config/misc.lua",
    "modules/tools.lua", "modules/config_schema.lua", "modules/shaders.lua", "modules/mirrors.lua",
    "modules/overlays.lua", "modules/resolutions.lua", "modules/actions.lua",
    "scripts/lint-config.lua", "scripts/gen-docs.lua",
}
for _, rel in ipairs(lua_files) do
    local okcode, out = syntax_ok(rel)
    ok(okcode, "syntax: " .. rel .. (not okcode and ("\n" .. out) or ""))
end

-- ==== 8. GEN-DOCS (M-02) ====
-- gen-docs harus jalan tanpa error dan regenerasi docs identik (idempoten).
local function run_gen_docs()
    local p = io.popen("luajit " .. root .. "scripts/gen-docs.lua 2>&1")
    local out = p:read("*a")
    local okcode = p:close()
    return okcode == true or okcode == 0, out
end
local before1 = io.open(root .. "docs/remaps.md", "r"):read("*a")
local before2 = io.open(root .. "docs/macros.md", "r"):read("*a")
local okcode, out = run_gen_docs()
ok(okcode, "gen-docs jalan tanpa error" .. (not okcode and ("\n" .. out) or ""))
local after1 = io.open(root .. "docs/remaps.md", "r"):read("*a")
local after2 = io.open(root .. "docs/macros.md", "r"):read("*a")
ok(after1 == before1 and after2 == before2, "gen-docs idempoten")

-- ==== 9. SCHEMA vs CONFIG (T-03) ====
local schema = require("modules.config_schema")
local schema_missing, schema_extra = {}, {}
local config_keys = {}
for _, part in ipairs({
    require("config.looks"),
    require("config.mirrors"),
    require("config.macros"),
    require("config.keyboard"),
    require("config.misc"),
}) do
    for k in pairs(part) do config_keys[k] = true end
end
for k in pairs(config_keys) do
    if schema.keys[k] == nil then schema_missing[#schema_missing + 1] = k end
end
for k in pairs(schema.keys) do
    if not config_keys[k] then schema_extra[#schema_extra + 1] = k end
end
table.sort(schema_missing)
table.sort(schema_extra)
ok(#schema_missing == 0, "key config tidak ada di schema: " .. table.concat(schema_missing, ", "))
ok(#schema_extra == 0, "key schema tidak ada di config: " .. table.concat(schema_extra, ", "))

-- ==== 10. SUMMARY ====
print("")
print("RESULT: " .. passed .. " passed, " .. failed .. " failed")
if failed > 0 then
    os.exit(1)
end
print("ALL TESTS PASSED")
