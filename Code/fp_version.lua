-- Flexible Passages -- canonical runtime version information.

-- Local, Steam and Paradox copies of this mod can be enabled together. The game
-- runs each copy's files with its own CurrentModDef and environment. Only the
-- newest enabled copy proceeds (a tie goes to the copy loaded last); every other
-- copy stops at the top of each file, before it defines, hooks or registers
-- anything, so passage patches and the Mods options entry are installed once.
local this = rawget(_G, "CurrentModDef")
local newest, ignored = this, {}
if this then
	for _, mod in ipairs(rawget(_G, "ModsLoaded") or {}) do
		if mod.id == this.id and (tonumber(mod.version) or 0) >= (tonumber(newest.version) or 0) then
			newest = mod
		end
	end
	for _, mod in ipairs(rawget(_G, "ModsLoaded") or {}) do
		if mod.id == this.id and mod ~= newest then
			ignored[#ignored + 1] = string.format("%s v%s", tostring(mod.source), tostring(mod.version))
		end
	end
end
-- In a mod environment _G is the copy's own environment, so this flag is per copy.
rawset(_G, "FlexiblePassagesActive", newest == this)
if newest ~= this then return end

local FlexiblePassages = rawget(_G, "FlexiblePassages")
if type(FlexiblePassages) ~= "table" then
	FlexiblePassages = {}
	rawset(_G, "FlexiblePassages", FlexiblePassages)
end

FlexiblePassages.Version = {
	MOD_ID = "FlexiblePassages",
	MOD_TITLE = "Flexible Passages",
	MOD_FOLDER = "flexible-passages",
	METADATA_VERSION = 16,
	VERSION_TEXT = "1.1.0",
	GAME_LUA_REVISION = rawget(_G, "LuaRevision"),
	IGNORED_COPIES = ignored,
}
