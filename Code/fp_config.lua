-- Flexible Passages -- central configuration and feature flags.
if rawget(_G, "FlexiblePassagesActive") == false then return end -- a newer enabled copy runs instead (fp_version.lua)

local FlexiblePassages = rawget(_G, "FlexiblePassages")
if type(FlexiblePassages) ~= "table" then
	FlexiblePassages = {}
	rawset(_G, "FlexiblePassages", FlexiblePassages)
end

FlexiblePassages.Config = {
	ENABLE_FLEXIBLE_PASSAGE_CONSTRUCTION = true,
	ENABLE_TILE_SNAPPED_CONTROL_POINTS = true,
	ENABLE_FIXED_POINT_RELEASE = false,

	-- Options > Mods > Flexible Passages (Info page and the player's on/off toggle).
	ENABLE_OPTIONS_MENU = true,
	-- Account option (AccountStorage.Options), never written into saved games.
	OPTION_ENABLED_ID = "FlexiblePassages_Enabled",
	OPTION_ENABLED_DEFAULT = true,

	DEBUG_LOGS = false,
	DEBUG_LIFECYCLE = false,
	DEBUG_VALIDATION = false,
	DEBUG_CONSTRUCTION = false,
	DEBUG_VANILLA_CONSTRUCTION = false,
	DEBUG_OPTIONS = false,
}
