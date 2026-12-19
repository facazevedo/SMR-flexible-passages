-- Flexible Passages -- player-facing text with stable IDs for the native translation tables.
if rawget(_G, "FlexiblePassagesActive") == false then return end -- a newer enabled copy runs instead (fp_version.lua)

local FlexiblePassages = rawget(_G, "FlexiblePassages")
if type(FlexiblePassages) ~= "table" then
	FlexiblePassages = {}
	rawset(_G, "FlexiblePassages", FlexiblePassages)
end

local Localization = {}

-- IDs 3755970210xx belong to this mod (Steam item 3755970210). Localization/fp_<Language>.csv
-- translates them for every official game language; English uses the text below.
local messages = {
	mods = {375597021001, "Mods"},
	info = {375597021002, "Info"},
	option_enabled = {375597021003, "Flexible passage anchors"},
	info_intro = {375597021004, "Flexible Passages lets you bend dome passages around obstacles by anchoring them to tiles."},
	info_how = {375597021005, "How to use"},
	info_start = {375597021006, "Choose <em>Passage</em> in the build menu and left-click a dome to start."},
	info_anchor = {375597021007, "<em>Left-click</em> a tile to anchor the passage there, then continue in a new direction."},
	info_undo = {375597021008, "<em>Right-click</em> to undo the last anchor point."},
	info_finish = {375597021009, "Left-click a second dome to complete the passage."},
	info_rules = {375597021010, "Placement rules"},
	info_rules_intro = {375597021011, "The game's usual rules still apply. A passage cannot be placed when:"},
	info_rule_bend = {375597021012, "The bend is too sharp."},
	info_rule_length = {375597021013, "The passage is too long."},
	info_rule_blocked = {375597021014, "The passage is blocked by terrain, objects, or reserved space."},
	info_options = {375597021015, "Options"},
	info_option_enabled = {375597021016, "<em><option></em> is on by default. Turn it off to place passages the usual way without disabling the mod."},
	info_notes = {375597021017, "Notes"},
	info_restart = {375597021018, "Quit and restart the game after enabling this mod to clear cached data."},
	info_saves = {375597021019, "Saved games do not require this mod. Passages you built remain after you disable it."},
}

Localization.Messages = messages

-- Returns a translatable T value. Must only be called at runtime, after the engine's T exists.
function Localization.Message(key, arguments)
	local message = messages[key]
	if message == nil then
		local log = FlexiblePassages.DebugLog
		if log then
			log.Error("Options", "Unknown localization key", {key = key})
		end
		return Untranslated(tostring(key))
	end
	if not arguments then
		return T(message[1], message[2])
	end
	local text = {message[1], message[2]}
	for name, value in pairs(arguments) do
		if type(value) == "string" then
			value = Untranslated(value)
		end
		text[name] = value
	end
	return T(text)
end

-- Plain string for comparisons against other mods' category names.
function Localization.Text(value)
	if IsT(value) then
		return _InternalTranslate(value)
	end
	return tostring(value or "")
end

FlexiblePassages.Localization = Localization
