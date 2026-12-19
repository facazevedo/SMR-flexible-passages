-- Run from the repository root: lua tests/fp_localization_spec.lua
-- Translation tables, load order and save-safety metadata stay consistent.
local checks = 0
local function expect(value, message)
    checks = checks + 1
    assert(value, message)
end

local function read(path)
    local file = assert(io.open(path, "rb"))
    local data = file:read("a")
    file:close()
    return data
end

-- The official game languages besides English (the game's Local/*.fpk packs).
local LANGUAGES = { "Brazilian", "French", "German", "Polish", "Russian", "Schinese", "Spanish", "Turkish" }

local env = setmetatable({ OnMsg = {} }, { __index = _G })
env._G = env
for _, file in ipairs({ "fp_version", "fp_config", "fp_debug", "fp_localization" }) do
    assert(loadfile("Code/" .. file .. ".lua", "t", env))()
end
local messages = env.FlexiblePassages.Localization.Messages

local ids, count = {}, 0
for key, message in pairs(messages) do
    count = count + 1
    expect(ids[message[1]] == nil, "localization ID " .. message[1] .. " is unique")
    ids[message[1]] = { key = key, text = message[2] }
    expect(tostring(message[1]):sub(1, 10) == "3755970210", key .. " uses this mod's ID range")
end

local function parse_csv(data)
    local rows, row, field, i, quoted = {}, {}, {}, 1, false
    while i <= #data do
        local c = data:sub(i, i)
        if quoted then
            if c == '"' and data:sub(i + 1, i + 1) == '"' then field[#field + 1] = '"'; i = i + 1
            elseif c == '"' then quoted = false
            else field[#field + 1] = c end
        elseif c == '"' then quoted = true
        elseif c == "," then row[#row + 1] = table.concat(field); field = {}
        elseif c == "\r" then
        elseif c == "\n" then row[#row + 1] = table.concat(field); rows[#rows + 1] = row; row, field = {}, {}
        else field[#field + 1] = c end
        i = i + 1
    end
    if #field > 0 or #row > 0 then row[#row + 1] = table.concat(field); rows[#rows + 1] = row end
    return rows
end

local function tags(text)
    local found = {}
    for tag in text:gmatch("<[^>]+>") do found[#found + 1] = tag end
    table.sort(found)
    return table.concat(found, " ")
end

local metadata = read("metadata.lua")
local items = read("items.lua")
for _, language in ipairs(LANGUAGES) do
    local path = "Localization/fp_" .. language .. ".csv"
    local data = read(path)
    expect(data:sub(1, 3) ~= "\239\187\191", path .. " is UTF-8 without a byte order mark")
    local rows = parse_csv(data)
    expect(rows[1][1] == "ID" and rows[1][2] == "Text" and rows[1][3] == "Translation", path .. " has the native header")
    local seen = 0
    for index = 2, #rows do
        local row = rows[index]
        local entry = ids[tonumber(row[1])]
        expect(entry ~= nil, path .. " row " .. index .. " uses a known ID")
        expect(row[2] == entry.text, path .. " " .. entry.key .. " source text matches the code")
        expect(row[3] ~= "" and row[3] ~= nil, path .. " " .. entry.key .. " is translated")
        expect(tags(row[3]) == tags(entry.text), path .. " " .. entry.key .. " keeps its tags")
        seen = seen + 1
    end
    expect(seen == count, path .. " translates every message")
    local filename = 'Mod/FlexiblePassages/Localization/fp_' .. language .. '.csv'
    expect(metadata:find(filename, 1, true) ~= nil, "metadata.lua loads the " .. language .. " table")
    expect(items:find(filename, 1, true) ~= nil, "items.lua lists the " .. language .. " table")
end

-- Saves must load without this mod: the game skips optional mods in GetMissingMods.
expect(metadata:find("'optional_mod', true", 1, true) ~= nil, "metadata marks the mod optional for saved games")

-- Every code file is listed once, in the same order, in metadata.lua and items.lua.
local code = {}
for name in metadata:match("'code', (%b{})"):gmatch('"(Code/[^"]+)"') do code[#code + 1] = name end
local listed = {}
for name in items:gmatch("'CodeFileName', \"(Code/[^\"]+)\"") do listed[#listed + 1] = name end
expect(table.concat(code, ",") == table.concat(listed, ","), "metadata.lua and items.lua share one load order")
for _, name in ipairs(code) do expect(io.open(name, "rb") ~= nil, name .. " exists") end
local function position(name)
    for index, value in ipairs(code) do if value == name then return index end end
end
expect(position("Code/fp_version.lua") == 1, "the copy guard loads first")
expect(position("Code/fp_localization.lua") < position("Code/fp_options.lua"), "localization loads before options")
expect(position("Code/fp_options.lua") < position("Code/fp_lifecycle.lua"), "options load before the lifecycle")
expect(code[#code] == "Code/FlexiblePassages.lua", "the entry file loads last")

local version = env.FlexiblePassages.Version.METADATA_VERSION
expect(metadata:find("'version', " .. version .. ",", 1, true) ~= nil, "fp_version.lua and metadata.lua agree on the version")

print("PASS: " .. checks .. " localization and metadata checks")
