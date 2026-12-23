-- scripts/gen-docs.lua
-- Generate docs/remaps.md, docs/macros.md, and docs/config.md from repo data.
-- Run from anywhere:
--   luajit scripts/gen-docs.lua          (all docs)
--   luajit scripts/gen-docs.lua config   (docs/config.md only)

local script_dir = arg[0]:match("^(.*)[/\\][^/\\]+$") or "."
local root = script_dir .. "/.."
package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path

local mode = arg[1] or "all"

local function die(msg, line)
    io.stderr:write("ERROR: " .. msg .. (line and (" (line " .. line .. ")") or "") .. "\n")
    os.exit(1)
end

local function read_lines(path)
    local f, err = io.open(path, "r")
    if not f then die("cannot open " .. path .. ": " .. err) end
    local lines = {}
    for l in f:lines() do lines[#lines + 1] = l end
    f:close()
    return lines
end

local function ensure_docs_dir()
    os.execute('mkdir -p "' .. root .. '/docs"')
end

local function write_doc(name, content)
    ensure_docs_dir()
    local f, err = io.open(root .. "/docs/" .. name, "w")
    if not f then die("cannot write docs/" .. name .. ": " .. err) end
    f:write(content)
    f:close()
    print("docs/" .. name .. " updated")
end

local function sorted_keys(tbl)
    local keys = {}
    for k in pairs(tbl) do keys[#keys + 1] = k end
    table.sort(keys)
    return keys
end

local function cell(s)
    return tostring(s):gsub("|", "\\|")
end

-- Parser for files shaped like `return { ... }` with `-- ==== X ====`
-- document titles and `-- text` group comments.
-- parse_entry(line) -> from, to or nil
local function parse_file(path, file_title, parse_entry)
    local lines = read_lines(path)
    local title = file_title
    local groups = {}
    local cur = nil
    local pending_comment = nil
    local seen_title = false

    for i, raw in ipairs(lines) do
        local line = raw:match("^%s*(.-)%s*$")
        if line ~= "" then
            if line == "return {" or line == "}" then
                -- table braces
            elseif line:match("^%s*%-%-%s*====%s*(.-)%s*====%s*$") then
                local t = line:match("^%s*%-%-%s*====%s*(.-)%s*====%s*$")
                if seen_title then die("duplicate document title", i) end
                if groups[1] or cur then die("document title must be at the top of the file", i) end
                title = t
                seen_title = true
            elseif line:match("^%s*%-%-%s*%[") then
                die("commented-out entries are not supported; enable or remove them", i)
            elseif line:match("^%s*%-%-") then
                local gtitle = line:match("^%s*%-%-%s*(.-)%s*$")
                if pending_comment then
                    die("comment without an entry below it (comment on line " .. pending_comment .. ")", i)
                end
                cur = { title = gtitle, line = i, entries = {} }
                groups[#groups + 1] = cur
                pending_comment = i
            else
                local from, to = parse_entry(line)
                if not from then die("unrecognized line", i) end
                if not cur then die("entry without a group heading", i) end
                cur.entries[#cur.entries + 1] = { from = from, to = to }
                pending_comment = nil
            end
        end
    end
    if pending_comment then die("comment without an entry (line " .. pending_comment .. ")", #lines) end
    return title, groups
end

-- ==== remaps.lua ====
local function parse_remaps_entry(line)
    local from, to = line:match('^%s*%[%s*"([^"]+)"%s*%]%s*=%s*"([^"]+)"%s*,?%s*$')
    return from, to
end

-- ==== config/macros.lua ====
local function parse_macros_entry(line)
    local name, key = line:match('^%s*([%w_]+)%s*=%s*"([^"]+)"%s*,?%s*$')
    if name then return name, key end
    name, key = line:match('^%s*([%w_]+)%s*=%s*{%s*key%s*=%s*"([^"]+)"')
    if name then return name, key end
    return nil, nil
end

-- Group descriptions for the generated remaps and macros tables.
local DESCRIPTIONS = {
    -- remaps
    ["crafts: ow, wo, got"] = "Swaps A and O for crafting ow, wo, and got.",
    ["move to root in piechart"] = "Swaps grave and 0 to jump to the root in the pie chart.",
    ["remove word"] = "Swaps 2 and backspace to delete one word.",
    ["craft: ket"] = "Swaps Z and K for crafting ket.",
    ["craft: rm"] = "Maps 3 to M for crafting rm.",
    ["craft: tn"] = "Maps 5 to N for crafting tn.",
    ["craft: sh"] = "Maps 1 to H for crafting sh.",
    ["crafts: ie, wi"] = "Swaps I and Q for crafting ie and wi.",
    ["crafts: be, bre, br, bo, sb"] = "Swaps D and B for crafting be, bre, br, bo, and sb.",
    ["crafts: el, fl"] = "Swaps L and V for crafting el and fl.",
    ["crafts: pp, esp"] = "Swaps P and C for crafting pp and esp.",
    ["to easily open piechart, also without crouching"] = "Swaps RIGHTSHIFT and MOUSE4 so the pie chart is easy to open, even without crouching.",
    ["to select words from end to the beginning"] = "Swaps MOUSE5 and HOME to select words from the end to the beginning.",
    ["piechart"] = "Pie chart keys: 6 to 1, Y to 2, H to 3, N to 5.",
    -- macros
    ["resolution changes"] = "Resolution macros: thin, wide, and tall.",
    ["startup actions"] = "Actions that run at startup: toggle fullscreen and launch Paceman.",
    ["during game actions"] = "Actions during a run: toggle Ninjabrain Bot and toggle remaps.",
}

local function write_list_doc(name, doc_title, source_rel, groups, col1, col2)
    local out = {
        "# " .. doc_title,
        "",
        "This file is generated from `" .. source_rel .. "` by `scripts/gen-docs.lua`. Edit the source file; this file is overwritten on each run.",
        "",
    }
    for _, g in ipairs(groups) do
        out[#out + 1] = "## " .. g.title
        local desc = DESCRIPTIONS[g.title]
        if desc then
            out[#out + 1] = ""
            out[#out + 1] = desc
        end
        out[#out + 1] = ""
        out[#out + 1] = "| " .. col1 .. " | " .. col2 .. " |"
        out[#out + 1] = "| --- | --- |"
        for _, e in ipairs(g.entries) do
            out[#out + 1] = "| `" .. e.from .. "` | `" .. e.to .. "` |"
        end
        out[#out + 1] = ""
    end
    write_doc(name, table.concat(out, "\n"))
end

local function gen_remaps_and_macros()
    local remaps_title, remaps_groups = parse_file(root .. "/remaps.lua", "Remaps", parse_remaps_entry)
    local macros_title, macros_groups = parse_file(root .. "/config/macros.lua", "Macros", parse_macros_entry)
    write_list_doc("remaps.md", remaps_title, "remaps.lua", remaps_groups, "Key", "Becomes")
    write_list_doc("macros.md", macros_title, "config/macros.lua", macros_groups, "Action", "Key")
end

-- ==== docs/config.md from modules/config_schema.lua ====
local CONFIG_FILES = {
    "config/looks.lua",
    "config/mirrors.lua",
    "config/macros.lua",
    "config/keyboard.lua",
    "config/misc.lua",
}

local function type_label(spec)
    local t = spec.type
    if t == "hex" then return "hex string" end
    if t == "resolution" then return "{ width, height }" end
    if t == "keybind" then return "keybind string" end
    if t == "enum" then return "one of: " .. table.concat(spec.values, ", ") end
    if t == "hex_list" then return "list of hex strings" end
    if t == "mirrors" then return "table of mirror entries" end
    if t == "shader_ref" then return "shader name or shader table" end
    if t == "res" then return "resolution alias, { width, height }, or list of them" end
    if t == "macro" or t == "table" then return "table" end
    return tostring(t)
end

local function add_field_rows(rows, base, fields, with_applies)
    for _, name in ipairs(sorted_keys(fields)) do
        local spec = fields[name]
        local path = base and (base .. "." .. name) or name
        local row = { "`" .. path .. "`", type_label(spec) }
        if with_applies then
            local applies = "both"
            if spec.applies_to then applies = table.concat(spec.applies_to, ", ") end
            row[#row + 1] = applies
        end
        row[#row + 1] = spec.desc or ""
        rows[#rows + 1] = row
        if spec.type == "table" and spec.fields then
            add_field_rows(rows, path, spec.fields, with_applies)
        end
    end
end

local function render_rows(rows, columns)
    local out = {}
    out[#out + 1] = "| " .. table.concat(columns, " | ") .. " |"
    local sep = {}
    for _ = 1, #columns do sep[#sep + 1] = "---" end
    out[#out + 1] = "| " .. table.concat(sep, " | ") .. " |"
    for _, row in ipairs(rows) do
        local escaped = {}
        for i = 1, #columns do
            escaped[i] = cell(row[i] or "")
        end
        out[#out + 1] = "| " .. table.concat(escaped, " | ") .. " |"
    end
    return table.concat(out, "\n")
end

local function gen_config()
    local schema = require("modules.config_schema")
    local out = {
        "# Config reference",
        "",
        "This file is generated from `modules/config_schema.lua` by `scripts/gen-docs.lua`. Edit the schema file; this file is overwritten on each run.",
        "",
        "Regenerate it with `luajit scripts/gen-docs.lua config`. Run `just lint` after changing config keys or fields.",
        "",
    }

    for _, file in ipairs(CONFIG_FILES) do
        local rows = {}
        for _, key in ipairs(sorted_keys(schema.keys)) do
            local spec = schema.keys[key]
            if spec.file == file then
                rows[#rows + 1] = { "`" .. key .. "`", type_label(spec), spec.desc or "" }
                if spec.fields then
                    add_field_rows(rows, key, spec.fields, false)
                end
            end
        end
        out[#out + 1] = "## Keys in `" .. file .. "`"
        out[#out + 1] = ""
        out[#out + 1] = render_rows(rows, { "Key", "Type", "Description" })
        out[#out + 1] = ""
    end

    local optional_rows = {}
    for _, key in ipairs(sorted_keys(schema.optional_keys or {})) do
        local spec = schema.optional_keys[key]
        optional_rows[#optional_rows + 1] = { "`" .. key .. "`", type_label(spec), spec.desc or "" }
    end
    out[#out + 1] = "## Optional keys"
    out[#out + 1] = ""
    out[#out + 1] = "These keys work but are not present in the default config files."
    out[#out + 1] = ""
    out[#out + 1] = render_rows(optional_rows, { "Key", "Type", "Description" })
    out[#out + 1] = ""

    local mirror_rows = {}
    for _, name in ipairs(sorted_keys(schema.mirror_fields)) do
        local spec = schema.mirror_fields[name]
        mirror_rows[#mirror_rows + 1] = { "`" .. name .. "`", type_label(spec), spec.desc or "" }
        if spec.type == "table" and spec.fields then
            add_field_rows(mirror_rows, name, spec.fields, false)
        end
    end
    out[#out + 1] = "## Mirror fields"
    out[#out + 1] = ""
    out[#out + 1] = "Each entry in `custom` is a table with these fields."
    out[#out + 1] = ""
    out[#out + 1] = render_rows(mirror_rows, { "Field", "Type", "Description" })
    out[#out + 1] = ""

    local shader_rows = {}
    for _, name in ipairs(sorted_keys(schema.shader_fields)) do
        local spec = schema.shader_fields[name]
        local applies = "both"
        if spec.applies_to then applies = table.concat(spec.applies_to, ", ") end
        shader_rows[#shader_rows + 1] = { "`" .. name .. "`", type_label(spec), applies, spec.desc or "" }
        if spec.type == "table" and spec.fields then
            add_field_rows(shader_rows, name, spec.fields, true)
        end
    end

    out[#out + 1] = "## Shader fields"
    out[#out + 1] = ""
    out[#out + 1] = "A mirror `shader` table uses these fields. The `type` field selects the shader kind."
    out[#out + 1] = ""
    out[#out + 1] = render_rows(shader_rows, { "Field", "Type", "Applies to", "Description" })
    out[#out + 1] = ""

    out[#out + 1] = "## Example mirrors"
    out[#out + 1] = ""
    out[#out + 1] = "Text shader mirror with a stroke outline:"
    out[#out + 1] = ""
    out[#out + 1] = "```lua"
    out[#out + 1] = "{"
    out[#out + 1] = '    res = "f3",'
    out[#out + 1] = "    src = { x = 336, y = 691, w = 20, h = 30 },"
    out[#out + 1] = "    dst = { x = 938, y = 868, scale = 2 },"
    out[#out + 1] = "    shader = {"
    out[#out + 1] = '        type = "text",'
    out[#out + 1] = '        color = "#ff0000",'
    out[#out + 1] = "        text_background = {"
    out[#out + 1] = '            type = "stroke",'
    out[#out + 1] = '            color = "#ffffff",'
    out[#out + 1] = "            size = 1,"
    out[#out + 1] = "        },"
    out[#out + 1] = "    },"
    out[#out + 1] = "},"
    out[#out + 1] = "```"
    out[#out + 1] = ""
    out[#out + 1] = "Color filter shader mirror:"
    out[#out + 1] = ""
    out[#out + 1] = "```lua"
    out[#out + 1] = "{"
    out[#out + 1] = '    res = "f3",'
    out[#out + 1] = "    src = { x = 1828, y = 860, w = 25, h = 31 },"
    out[#out + 1] = "    dst = { x = 1650, y = 720, scale = 8 },"
    out[#out + 1] = "    shader = {"
    out[#out + 1] = '        type = "color_filter",'
    out[#out + 1] = '        color_filter = "#4de1ca",'
    out[#out + 1] = '        color = "#87ffec",'
    out[#out + 1] = "        text_background = {"
    out[#out + 1] = '            type = "shadow",'
    out[#out + 1] = '            color = "#133832",'
    out[#out + 1] = "        },"
    out[#out + 1] = "    },"
    out[#out + 1] = "},"
    out[#out + 1] = "```"
    out[#out + 1] = ""

    write_doc("config.md", table.concat(out, "\n"))
end

if mode == "config" then
    gen_config()
elseif mode == "all" then
    gen_remaps_and_macros()
    gen_config()
else
    die("unknown mode '" .. tostring(mode) .. "'; use 'config' or no argument")
end
