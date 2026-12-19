-- Flexible Passages -- Options > Mods > Flexible Passages (Info page and the on/off toggle).
if rawget(_G, "FlexiblePassagesActive") == false then return end -- a newer enabled copy runs instead (fp_version.lua)

-- The game's own "Mod Options" category (id "ModOptions") is shared by every mod that
-- follows this pattern: whichever mod installs first relabels it "MODS", makes it visible
-- and adds its own entry; each mod adds its row to the list and the list is kept sorted
-- A to Z by displayed name, so the order does not depend on load order. Hooks are owned
-- per mod and released on uninstall without overwriting another mod's later hooks.
--
-- The toggle uses "account" storage (AccountStorage.Options), so nothing is written into
-- saved games and a save never depends on this mod.

local FlexiblePassages = rawget(_G, "FlexiblePassages")
if type(FlexiblePassages) ~= "table" then
	FlexiblePassages = {}
	rawset(_G, "FlexiblePassages", FlexiblePassages)
end

local Options = {}

local PAGE_ID = "FlexiblePassages"
local ROW_ID = "idFlexiblePassagesModsEntry"
local INFO_ENTRY_ID = "idFlexiblePassagesInfoEntry"
local INFO_PANEL_ID = "idFlexiblePassagesInfoPanel"
local CHECKBOX_ID = "idFlexiblePassagesCheckbox"
local SORT_THREAD = "FlexiblePassagesSortMods"

local function Config()
	return FlexiblePassages.Config or {}
end

local function Log(level, message, data)
	local log = FlexiblePassages.DebugLog
	if log then
		log[level]("Options", message, data)
	end
end

local function localized(key, arguments)
	return FlexiblePassages.Localization.Message(key, arguments)
end

local function settings()
	local cfg = Config()
	return {
		{id = cfg.OPTION_ENABLED_ID, label = "option_enabled", default = cfg.OPTION_ENABLED_DEFAULT == true},
	}
end

-- Built lazily: T() and Untranslated() exist only once the engine is running.
local page, info
local guide_sections = {
	{"info_how", "info_start", "info_anchor", "info_undo", "info_finish"},
	{"info_rules", "info_rules_intro", "info_rule_bend", "info_rule_length", "info_rule_blocked"},
	{"info_options", "info_option_enabled"},
	{"info_notes", "info_restart", "info_saves"},
}
local guide_bullets = {info_rules_intro = false}
local guide_options = {info_option_enabled = "option_enabled"}

local category, visibility, properties
local lists = setmetatable({}, {__mode = "k"})
local labels = setmetatable({}, {__mode = "k"})
local option_rows = setmetatable({}, {__mode = "k"})
local info_windows = setmetatable({}, {__mode = "k"})
local info_lists = setmetatable({}, {__mode = "k"})

local function Page()
	if not page then
		local title = (FlexiblePassages.Version or {}).MOD_TITLE or "Flexible Passages"
		page = {id = PAGE_ID, display_name = Untranslated(title), caps_name = Untranslated(string.upper(title))}
		info = {name = T{"<uppercase(title)>", title = localized("info")}, items = empty_table}
	end
	return page
end

local function mods_caps()
	return T{"<uppercase(mods)>", mods = localized("mods")}
end

local function valid(window)
	return window and window.window_state ~= "destroying" and window.window_state ~= "destroyed"
end

local function native_hidden()
	return not HasModsWithOptions()
end

-- Current value of a toggle: the player's account choice, else its default.
-- AccountStorage is hidden from mod code (ModEnvBlacklist); the engine's accessor reads
-- AccountStorage.Options and falls back to the OptionsObject class default.
local function stored_value(setting)
	local getter = rawget(_G, "GetAccountStorageOptionValue")
	local stored
	if type(getter) == "function" then
		stored = getter(setting.id)
	end
	if stored == nil then
		return setting.default
	end
	return stored == true
end

function Options.IsFeatureEnabled()
	local cfg = Config()
	if cfg.ENABLE_OPTIONS_MENU ~= true then
		return true
	end
	return stored_value(settings()[1])
end

local function release_category()
	if not visibility then return end
	visibility.enabled = false
	if category.no_edit == visibility.wrapper then
		category.no_edit = visibility.original
		if category.FlexiblePassagesCreated and native_hidden() then
			table.remove_value(OptionsCategories, category)
		end
	end
	category, visibility = nil, nil
end

local function shared_category()
	local native
	local label = FlexiblePassages.Localization.Text(localized("mods")):lower()
	for _, candidate in ipairs(OptionsCategories) do
		if candidate.id == "ModOptions" then
			native = candidate
		else
			local name = FlexiblePassages.Localization.Text(candidate.display_name):lower()
			if tostring(candidate.id):lower() == "mods" or name == "mods" or name == label then return candidate end
		end
	end
	if native then return native end
	native = {id = "ModOptions", display_name = localized("mods"), caps_name = mods_caps(),
		no_edit = native_hidden, FlexiblePassagesCreated = true}
	OptionsCategories[#OptionsCategories + 1] = native
	return native
end

-- Options objects that already exist were built before this property was added.
local function sync_options_objects()
	for _, setting in ipairs(settings()) do
		local default, value
		if properties then default, value = setting.default, stored_value(setting) end
		rawset(OptionsObject, setting.id, default)
		for _, obj in pairs({rawget(_G, "OptionsObj"), rawget(_G, "OptionsObjOriginal")}) do
			if type(obj) == "table" then
				rawset(obj, "props_cache", false)
				rawset(obj, setting.id, value)
			end
		end
	end
end

function Options.Install()
	if Config().ENABLE_OPTIONS_MENU ~= true then return end
	if type(rawget(_G, "OptionsCategories")) ~= "table" or not rawget(_G, "OptionsObject") then
		Log("Warn", "Options menu skipped: OptionsCategories or OptionsObject unavailable")
		return
	end
	Page()
	if not properties then properties = {} end
	local added
	for index, setting in ipairs(settings()) do
		local prop = properties[setting.id]
		if not prop or not table.find(OptionsObject.properties, prop) then
			prop = {id = setting.id, name = localized(setting.label), category = PAGE_ID,
				storage = "account", editor = "bool", default = setting.default, SortKey = 10 * index}
			properties[setting.id] = prop
			OptionsObject.properties[#OptionsObject.properties + 1] = prop
			added = true
		end
	end
	if added then sync_options_objects() end
	local chosen = shared_category()
	if chosen == category then return end
	release_category()
	category = chosen
	local hook = {enabled = true, original = chosen.no_edit}
	hook.wrapper = function(...)
		if hook.enabled then return false end
		if type(hook.original) == "function" then return hook.original(...) end
		return hook.original
	end
	visibility, chosen.no_edit = hook, hook.wrapper
	Log("Info", "Installed Mods options entry", {category = chosen.id, created = chosen.FlexiblePassagesCreated == true,
		feature_enabled = Options.IsFeatureEnabled()})
end

local function is_mod_list(host)
	return host and category and (host.Mode == "mod_choice"
		or host.Mode == "properties" and host.mode_param == category)
end

local function set_label(row)
	local saved = labels[row] or {original = row.Text}
	saved.text = mods_caps()
	labels[row] = saved
	row:SetText(saved.text)
end

local function sort_mods(list, original)
	local old = {table.unpack(list)}
	local focused = list[list.focused_item]
	local selected = {}
	for _, index in ipairs(list.selection or empty_table) do
		if old[index] then selected[old[index]] = true end
	end
	original(list)

	local entries, slots, order = {}, {}, {}
	for index, row in ipairs(list) do
		if IsKindOf(row, "MenuEntrySmall") and (not row.Dock or row.Dock == "ignore") then
			entries[#entries + 1] = {row = row, text = Untranslated(TTranslate(row.Text, row.context))}
			slots[#slots + 1] = index
		end
	end
	-- A to Z by displayed name, like every other mod sharing the Mods list (TSort is ascending and
	-- stable). Equal names keep their input order, so repeated sorts by any peer are idempotent.
	for index = #old, 1, -1 do order[old[index]] = index end
	table.sort(entries, function(a, b) return order[a.row] < order[b.row] end)
	TSort(entries, "text", true)
	for index, slot in ipairs(slots) do list[slot] = entries[index].row end

	local selection, focus, changed = {}, false, false
	for index, row in ipairs(list) do
		if selected[row] then selection[#selection + 1] = index end
		if row == focused then focus = index end
		changed = changed or row ~= old[index]
	end
	list.selection, list.focused_item = selection, focus
	return changed
end

local function keep_sorted(list, state)
	if state.sort and list.SortChildren == state.sort.wrapper then return end
	if state.sort then state.sort.enabled = false end
	local hook = {enabled = true, original = list.SortChildren, field = rawget(list, "SortChildren")}
	hook.wrapper = function(self)
		if hook.enabled and is_mod_list(GetDialog(self)) then return sort_mods(self, hook.original) end
		return hook.original(self)
	end
	state.sort, list.SortChildren = hook, hook.wrapper
end

local function add_checkbox(row)
	if option_rows[row] then return end
	option_rows[row] = true
	local checkbox = XCheckButton:new({Id = CHECKBOX_ID, Text = "", HandleMouse = false,
		HandleKeyboard = false, IconColor = const.clrWhite, DisabledIconColor = const.clrGray,
		VAlign = "center"}, row)
	local original = row.OnPropUpdate
	row.OnPropUpdate = function(self, context, meta, value)
		original(self, context, meta, value)
		self.idOn:SetVisible(false)
		self.idOff:SetVisible(false)
		checkbox:SetCheck(value == true)
		checkbox:SetEnabled(self.enabled)
	end
	row:OnPropUpdate(row.context, row.prop_meta, ResolveValue(row.context, row.prop_meta.id))
	checkbox:Open()
end

-- Info is the first entry of this mod's page (ZOrder -1 places it above the options).
local function add_info_entry(list)
	if list:ResolveId(INFO_ENTRY_ID) then return end
	local row = MenuEntrySmall:new({Id = INFO_ENTRY_ID, Margins = box(10, 0, 0, 0), ZOrder = -1,
		TextStyle = "ListItem3R", OnPress = function(self) SetDialogMode(self, "items", info) end}, list)
	info_windows[row] = true
	row:SetText(localized("info"))
	row:Open()
	list:SortChildren()
end

local function show_info(list)
	if list:ResolveId(INFO_PANEL_ID) then return end
	if not info_lists[list] then
		local state = {partial = list.ShowPartialItems, uniform = list.UniformRowHeight, step = list.MouseWheelStep}
		info_lists[list] = state
		local scrollbar = list:ResolveId(list.VScroll)
		if valid(scrollbar) then
			state.scrollbar, state.dock, state.padding = scrollbar, scrollbar.Dock, scrollbar:GetPadding()
			local left, top, right, bottom = state.padding:xyxy()
			scrollbar:SetDock("right")
			scrollbar:SetPadding(box(0, top, left + right, bottom))
		end
	end
	list.ShowPartialItems = true
	list.UniformRowHeight = false
	list.MouseWheelStep = XScrollArea.MouseWheelStep
	local panel = InfopanelSection:new({Id = INFO_PANEL_ID, Title = Page().display_name,
		Icon = "", Margins = box(8, 8, 8, 0), MaxWidth = 560,
		HandleMouse = false, HandleKeyboard = false}, list)
	info_windows[panel] = true
	-- Extend the native frame's transparent top and right edges beyond the scroll viewport.
	for _, layer in ipairs(panel) do
		if layer == panel.idBackground or IsKindOf(layer, "XSeparatedBlurRect") then
			local left, top, right, bottom = layer:GetMargins():xyxy()
			layer:SetMargins(box(left, top - 8, right - 8, bottom))
		end
	end
	local content = panel.idContent
	content:SetLayoutVSpacing(5)
	InfopanelText:new({Text = localized("info_intro")}, content)
	local bullet = TLookupTag("<bullet>") .. Untranslated(" ")
	for _, section in ipairs(guide_sections) do
		InfopanelSectionTitle:new({Text = localized(section[1]), Margins = box(2, 7, 0, 0)}, content)
		for index = 2, #section do
			local key = section[index]
			local option = guide_options[key]
			local text = localized(key, option and {option = localized(option)})
			if guide_bullets[key] ~= false then text = bullet .. text end
			InfopanelText:new({Text = text}, content)
		end
	end
	panel:Open()
end

local function restore_info_list(list)
	local saved = info_lists[list]
	if not saved then return end
	if valid(list) then
		list.ShowPartialItems = saved.partial
		list.UniformRowHeight = saved.uniform
		list.MouseWheelStep = saved.step
	end
	if valid(saved.scrollbar) then
		saved.scrollbar:SetDock(saved.dock)
		saved.scrollbar:SetPadding(saved.padding)
	end
	info_lists[list] = nil
end

function Options.ContentRecreated(list)
	if not properties or not valid(list) or list.Id ~= "idList" or not GetParentOfKind(list, "OptionsContentWindow") then return end
	local host = GetDialog(list)
	if not host then return end
	if host.Mode == "items" and host.mode_param == info then
		show_info(list)
		return
	end
	restore_info_list(list)
	if host.Mode == "options" then
		for _, row in ipairs(list) do if row.context == category then set_label(row) end end
	elseif is_mod_list(host) then
		local state = lists[list] or {}
		lists[list] = state
		if not valid(state.row) then
			state.row = MenuEntrySmall:new({Id = ROW_ID, Margins = box(10, 0, 0, 0), TextStyle = "ListItem3R",
				OnPress = function(self)
					SetDialogMode(self, "properties", Page())
				end}, list)
			state.row:SetText(Page().display_name)
			state.row:Open()
		end
		local placeholder = list:ResolveId("idNoModsText")
		if valid(placeholder) and state.placeholder ~= placeholder then
			state.placeholder, state.was_visible, state.dock = placeholder, placeholder.Visible, placeholder.Dock
			placeholder:SetVisible(false)
			placeholder:SetDock("ignore")
		end
		keep_sorted(list, state)
		list:SortChildren()
		-- Let other Mods providers finish adding rows and installing their list hooks.
		list:CreateThread(SORT_THREAD, function()
			Sleep(0)
			if lists[list] ~= state or not valid(list) or not is_mod_list(GetDialog(list)) then return end
			keep_sorted(list, state)
			list:SortChildren()
			list:InvalidateMeasure()
		end)
		list:InvalidateMeasure()
	elseif host.Mode == "properties" and host.mode_param == page then
		for _, row in ipairs(list) do
			if row.prop_meta and properties[row.prop_meta.id] and IsKindOf(row, "PropBool") then add_checkbox(row) end
		end
		add_info_entry(list)
	end
end

function Options.DialogSetMode(dialog, mode)
	if mode == "options" and dialog.ResolveId and dialog:ResolveId("idOriginalModOptions") then Options.Install() end
end

function Options.TranslationChanged()
	if not properties then return end
	-- page and info hold T values that re-translate when displayed; keep their identity
	-- so an open Info page still matches its dialog mode parameter.
	for _, setting in ipairs(settings()) do
		if properties[setting.id] then properties[setting.id].name = localized(setting.label) end
	end
	for row in pairs(labels) do if valid(row) then set_label(row) end end
	for list in pairs(lists) do if valid(list) then list:InvalidateMeasure() end end
end

-- True when the applied options category is this mod's page.
function Options.IsOwnCategory(category_id)
	return category_id == PAGE_ID
end

function Options.Uninstall()
	for list in pairs(info_lists) do restore_info_list(list) end
	for window in pairs(info_windows) do
		if valid(window) then window:delete() end
		info_windows[window] = nil
	end
	for row in pairs(option_rows) do
		if valid(row) then row:delete() end
		option_rows[row] = nil
	end
	for list, state in pairs(lists) do
		local hook = state.sort
		if hook then
			hook.enabled = false
			if list.SortChildren == hook.wrapper then list.SortChildren = hook.field end
		end
		if valid(state.row) then state.row:delete() end
		if valid(list) then
			list:DeleteThread(SORT_THREAD)
			local has_entries = table.findfirst(list, function(_, row) return IsKindOf(row, "MenuEntrySmall") end)
			if not has_entries and valid(state.placeholder) then
				state.placeholder:SetVisible(state.was_visible)
				state.placeholder:SetDock(state.dock)
			end
			list:InvalidateMeasure()
		end
		lists[list] = nil
	end
	for row, saved in pairs(labels) do
		if valid(row) and row.Text == saved.text then row:SetText(saved.original) end
		labels[row] = nil
	end
	if properties then
		for _, prop in pairs(properties) do table.remove_value(OptionsObject.properties, prop) end
		properties = nil
		sync_options_objects()
	end
	release_category()
	Log("Info", "Uninstalled Mods options entry")
end

FlexiblePassages.Options = Options
