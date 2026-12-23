-- scripts/lint-config.lua
-- Validate config/*.lua and mirror/shader fields against modules/config_schema.lua.
-- Run from anywhere: luajit scripts/lint-config.lua

local script_dir = arg[0]:match("^(.*)[/\\][^/\\]+$") or "."
local root = script_dir .. "/.."
package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path

local schema = require("modules.config_schema")
local errors = {}

local function err(file, path, msg)
    errors[#errors + 1] = string.format("ERROR: %s %s: %s", file, path, msg)
end

local function sorted_keys(tbl)
    local keys = {}
    for k in pairs(tbl) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end

local function path_seg(k)
    if type(k) == "number" then
        return "[" .. k .. "]"
    end
    return "." .. tostring(k)
end

local function is_hex(v)
    return type(v) == "string"
        and (v:match("^#%x%x%x$") or v:match("^#%x%x%x%x%x%x$") or v:match("^#%x%x%x%x%x%x%x%x$")) ~= nil
end

local RES_ALIASES = {
    thin = true,
    tall = true,
    eye_zoom = true,
    wide = true,
    f3 = true,
}

local SHADER_TYPES = {
    text = true,
    color_filter = true,
}

local function valid_res_shape(v)
    if type(v) == "string" then
        return RES_ALIASES[v] == true
    end
    if type(v) ~= "table" then
        return false
    end
    if type(v[1]) == "number" and type(v[2]) == "number" and #v == 2 then
        return true
    end
    if #v == 0 then
        return false
    end
    for _, item in ipairs(v) do
        if type(item) == "string" then
            if not RES_ALIASES[item] then return false end
        elseif type(item) == "table" then
            if not (type(item[1]) == "number" and type(item[2]) == "number" and #item == 2) then
                return false
            end
        else
            return false
        end
    end
    return true
end

local check_typed

local function check_fields(file, base, tbl, fields, shader_type)
    for _, k in ipairs(sorted_keys(tbl)) do
        local spec = fields[k]
        local p = base .. path_seg(k)
        if not spec then
            err(file, p, "unknown field")
        else
            if spec.applies_to and shader_type and SHADER_TYPES[shader_type] then
                local allowed = false
                for _, st in ipairs(spec.applies_to) do
                    if st == shader_type then allowed = true end
                end
                if not allowed then
                    err(file, p, "field does not apply to shader type " .. shader_type)
                end
            end
            check_typed(file, p, tbl[k], spec, shader_type)
        end
    end
    for fname, spec in pairs(fields) do
        if spec.required and tbl[fname] == nil then
            err(file, base .. path_seg(fname), "missing required field")
        end
    end
end

local function check_mirrors(file, base, tbl)
    for _, k in ipairs(sorted_keys(tbl)) do
        local entry = tbl[k]
        local p = base .. path_seg(k)
        if type(entry) ~= "table" then
            err(file, p, "expected table, got " .. type(entry))
        else
            check_fields(file, p, entry, schema.mirror_fields)
            if entry.enabled ~= false then
                if entry.src == nil then
                    err(file, p .. ".src", "missing required field")
                end
                if entry.dst == nil then
                    err(file, p .. ".dst", "missing required field")
                end
            end
            if type(entry.dst) == "table" then
                if entry.dst.w == nil and entry.dst.scale == nil then
                    err(file, p .. ".dst.w", "width or scale is required")
                end
                if entry.dst.h == nil and entry.dst.scale == nil then
                    err(file, p .. ".dst.h", "height or scale is required")
                end
            end
        end
    end
end

check_typed = function(file, path, v, spec, shader_type)
    local t = spec.type
    if t == "boolean" then
        if type(v) ~= "boolean" then
            err(file, path, "expected boolean, got " .. type(v))
        end
    elseif t == "string" then
        if type(v) ~= "string" then
            err(file, path, "expected string, got " .. type(v))
        end
    elseif t == "keybind" then
        if type(v) ~= "string" then
            err(file, path, "expected keybind string, got " .. type(v))
        elseif v == "" then
            err(file, path, "expected non-empty keybind string")
        end
    elseif t == "hex" then
        if not is_hex(v) then
            err(file, path, "expected hex color string like #FFFFFF, got " .. tostring(v))
        end
    elseif t == "number" then
        if type(v) ~= "number" then
            err(file, path, "expected number, got " .. type(v))
        elseif (spec.min and v < spec.min) or (spec.max and v > spec.max) then
            err(file, path, "number out of range")
        end
    elseif t == "enum" then
        local found = false
        for _, allowed in ipairs(spec.values) do
            if v == allowed then found = true end
        end
        if not found then
            err(file, path, "invalid value " .. tostring(v) .. "; expected one of " .. table.concat(spec.values, ", "))
        end
    elseif t == "resolution" then
        if type(v) ~= "table" or type(v[1]) ~= "number" or type(v[2]) ~= "number" or #v ~= 2 then
            err(file, path, "expected resolution { width, height }, got " .. type(v))
        end
    elseif t == "hex_list" then
        if type(v) ~= "table" or #v == 0 then
            err(file, path, "expected non-empty list of hex colors")
        else
            for i, item in ipairs(v) do
                if not is_hex(item) then
                    err(file, path .. "[" .. i .. "]", "expected hex color string like #FFFFFF, got " .. tostring(item))
                end
            end
        end
    elseif t == "res" then
        if not valid_res_shape(v) then
            err(file, path, "invalid res value; use a resolution alias, { width, height }, or a list of them")
        end
    elseif t == "table" then
        if type(v) ~= "table" then
            err(file, path, "expected table, got " .. type(v))
        elseif spec.fields then
            check_fields(file, path, v, spec.fields)
        end
    elseif t == "macro" then
        if type(v) ~= "table" then
            err(file, path, "expected table, got " .. type(v))
        else
            check_fields(file, path, v, spec.fields)
        end
    elseif t == "mirrors" then
        if type(v) ~= "table" then
            err(file, path, "expected table, got " .. type(v))
        else
            check_mirrors(file, path, v)
        end
    elseif t == "shader_ref" then
        if type(v) == "string" then
            if v == "" then
                err(file, path, "expected non-empty shader name")
            end
        elseif type(v) == "table" then
            local st = type(v.type) == "string" and v.type or nil
            check_fields(file, path, v, schema.shader_fields, st)
        else
            err(file, path, "expected shader name or shader table, got " .. type(v))
        end
    else
        err(file, path, "unsupported schema type " .. tostring(t))
    end
end

-- ==== LOAD CONFIG FILES ====
local config_files = {
    "config/looks.lua",
    "config/mirrors.lua",
    "config/macros.lua",
    "config/keyboard.lua",
    "config/misc.lua",
}

for _, rel in ipairs(config_files) do
    local ok, part = pcall(require, rel:gsub("%.lua$", ""):gsub("/", "."))
    if not ok or type(part) ~= "table" then
        err(rel, "(file)", "failed to load config table")
    else
        for _, k in ipairs(sorted_keys(part)) do
            local spec = schema.keys[k] or schema.optional_keys[k]
            if not spec then
                err(rel, tostring(k), "unknown key")
            else
                if schema.keys[k] and spec.file ~= rel then
                    err(rel, tostring(k), "key belongs in " .. spec.file)
                end
                check_typed(rel, tostring(k), part[k], spec)
            end
        end
    end
end

-- ==== DEAD KEY CHECK ====
local function list_lua_dir(dir)
    local files = {}
    local p = io.popen('ls -1 "' .. dir .. '" 2>/dev/null')
    if not p then return files end
    for name in p:lines() do
        if name:match("%.lua$") then
            files[#files + 1] = dir .. "/" .. name
        end
    end
    p:close()
    return files
end

local code_chunks = {}
local scan_files = { root .. "/main.lua", root .. "/extras.lua" }
for _, f in ipairs(list_lua_dir(root .. "/modules")) do scan_files[#scan_files + 1] = f end
for _, f in ipairs(list_lua_dir(root .. "/scripts")) do scan_files[#scan_files + 1] = f end
for _, path in ipairs(scan_files) do
    local f = io.open(path, "r")
    if f then
        code_chunks[#code_chunks + 1] = f:read("*a")
        f:close()
    end
end
local code = table.concat(code_chunks, "\n")

local function is_referenced(key)
    local pat_dot = "cfg%." .. key .. "%f[%W]"
    local pat_bracket = "cfg%[%s*[\"']" .. key .. "[\"']%s*%]"
    return code:find(pat_dot) ~= nil or code:find(pat_bracket) ~= nil
end

for _, k in ipairs(sorted_keys(schema.keys)) do
    local spec = schema.keys[k]
    if not schema.dead_key_allowlist[k] and not is_referenced(k) then
        err(spec.file, tostring(k), "key is not referenced in code; add it to dead_key_allowlist if it is intentional")
    end
end

-- ==== REPORT ====
if #errors > 0 then
    for _, line in ipairs(errors) do
        io.stderr:write(line .. "\n")
    end
    os.exit(1)
end

print("lint: config OK")
