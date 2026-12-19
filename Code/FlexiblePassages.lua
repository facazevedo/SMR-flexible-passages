-- Flexible Passages -- main entry file.
if rawget(_G, "FlexiblePassagesActive") == false then return end -- a newer enabled copy runs instead (fp_version.lua)

local function FP_Init(reason)
	local mod = rawget(_G, "FlexiblePassages")
	if type(mod) ~= "table" or mod.Lifecycle == nil then
		return false
	end

	return mod.Lifecycle.Enable(reason)
end

-- Mod code loads before the engine rebuilds its classes. Patching here would
-- capture the old controller and leave stale ownership state after ClassesBuilt.

function OnMsg.ClassesBuilt()
	FP_Init("ClassesBuilt")
end

function OnMsg.CityStart()
	FP_Init("CityStart")
end

function OnMsg.LoadGame()
	FP_Init("LoadGame")
end

function OnMsg.DoneGame()
	local mod = rawget(_G, "FlexiblePassages")
	if type(mod) == "table" and mod.Lifecycle ~= nil then
		mod.Lifecycle.Disable("DoneGame")
	end
end

local function FP_Options()
	local mod = rawget(_G, "FlexiblePassages")
	return type(mod) == "table" and mod.Options or nil
end

function OnMsg.ModUnloadLua(mod_id)
	if mod_id ~= "FlexiblePassages" then return end
	local mod = rawget(_G, "FlexiblePassages")
	if type(mod) == "table" and mod.Lifecycle ~= nil then
		mod.Lifecycle.Disable("ModUnloadLua")
	end
	local options = FP_Options()
	if options then options.Uninstall() end
end

-- Options > Mods > Flexible Passages.

function OnMsg.ClassesPostprocess()
	local options = FP_Options()
	if options then options.Install() end
end

function OnMsg.ModsReloaded()
	local options = FP_Options()
	if options then options.Install() end
end

function OnMsg.DialogSetMode(dialog, mode)
	local options = FP_Options()
	if options then options.DialogSetMode(dialog, mode) end
end

function OnMsg.XWindowRecreated(window)
	local options = FP_Options()
	if options then options.ContentRecreated(window) end
end

function OnMsg.TranslationChanged()
	local options = FP_Options()
	if options then options.TranslationChanged() end
end

-- Applying this mod's options page switches the passage patches on or off at once.
function OnMsg.GameOptionsChanged(category)
	local options = FP_Options()
	if options and options.IsOwnCategory(category) then
		FP_Init("OptionsChanged")
	end
end

function OnMsg.ReloadLua()
	local options = FP_Options()
	if options then options.Uninstall() end
end
