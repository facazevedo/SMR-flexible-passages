-- smr-harness scenarios for Flexible Passages (run: smr test --instance flexible-passages --project <repo>).
-- They drive the native passage tool and the native Options dialog in a live colony.

local MOD_ID = "FlexiblePassages"

local function mod()
    local def = table.find_value(ModsLoaded, "id", MOD_ID)
    return def and def.env and def.env.FlexiblePassages, def
end

local function ensure_colony()
    if UICity and CurrentMap and GetHUD() then return end
    DoneGame()
    InitNewGameMissionParams()
    NewGame(GetPGGameSettings())
    PGGameSettingsDestroy()
    SetNewGameDefaultSettings("regular", {NoUndergroundAndAsteroids = true})
    Game.idHintsMode = "off"
    HintsEnabled = "off"
    ChangeMap("PreGame")
    GetOverlayValues(-14 * 60, -134 * 60)
    GenerateRocketCargo()
    LoadingScreenOpen("idLoadingScreen", "StartGame")
    GenerateCurrentRandomMap()
    local loading_screen = GetLoadingScreenDialog()
    if loading_screen then loading_screen.FadeOutTime = 0 end
    LoadingScreenClose("idLoadingScreen", "StartGame")
end

local function ready(ctx)
    CloseIngameMainMenu()
    ensure_colony()
    ctx:wait_for(function() return UICity and GetHUD() and not GetLoadingScreenDialog() end, 60000)
    local popup = GetDialog("PopupNotification")
    if popup and popup.context and popup.context.id == "WelcomeGameInfo" then
        popup:ActionById("idChoice1"):OnAction(popup, "smr-harness")
    end
    CloseNotificationPopup()
    HintsEnabled = "off"
    if GetInGameInterfaceMode() ~= "selection" then GetInGameInterface():SetMode("selection") end
    local fp, def = mod()
    if not fp then ctx:fail("Flexible Passages is not loaded") end
    return fp, def
end

local function patched(fp)
    return fp.State.active == true and GridConstructionController.Activate == fp.State.patched_activate
end

-- Two Basic Domes about 20-24 hexes apart along one hex axis, placed directly (no construction).
local function place_dome_pair(ctx)
    local map, igi = CurrentMap, GetInGameInterface()
    local function dome_ok(pos)
        local controller = GetDefaultConstructionController()
        controller:UpdateCursor(pos, "force")
        return controller:GetConstructionState() ~= "error"
    end
    local sx, sy = terrain.GetMapSize(map)
    local dq, dr = HexNeighbours[1]:xy()
    igi:SetMode("construction", {template = "DomeBasic"})
    Sleep(50)
    local pair
    for y = sy / 4, 3 * sy / 4, 25 * guim do
        for x = sx / 4, 3 * sx / 4, 25 * guim do
            local pa = HexGetNearestCenter(point(x, y))
            if dome_ok(pa) then
                local qa, ra = WorldToHex(pa)
                for dist = 24, 20, -2 do
                    local pb = point(HexToWorld(qa + dist * dq, ra + dist * dr))
                    if dome_ok(pb) then pair = {pa, pb}; break end
                end
            end
            if pair then break end
        end
        if pair then break end
    end
    igi:SetMode("selection")
    Sleep(50)
    if not pair then ctx:fail("no free spot for two Basic Domes") end
    local domes = {}
    for index, pos in ipairs(pair) do
        local dome = PlaceBuildingIn("DomeBasic", map, {city = UICity})
        dome:SetPos(pos:SetTerrainZ(map))
        dome:ApplyToGrids()
        domes[index] = dome
    end
    return domes
end

local function dome_hexes(dome)
    local grid = CurrentMap.object_hex_grid
    local q0, r0 = WorldToHex(dome:GetPos())
    local hexes = {}
    for x = -8, 8 do
        for y = -8, 8 do
            if GetDomeAtHex(grid, q0 + x, r0 + y) == dome then hexes[#hexes + 1] = {q0 + x, r0 + y} end
        end
    end
    return hexes
end

local function hex_point(h) return point(HexToWorld(h[1], h[2])) end

local function passages()
    local list = {}
    CurrentMap:MapForEach("map", "Passage", function(o) list[#list + 1] = o end)
    return list
end

HARNESS.scenario("flexible_passages_runtime", function(ctx)
    local fp, def = ready(ctx)
    ctx:check(def.version == fp.Version.METADATA_VERSION, "metadata and code agree on the version")
    ctx:check(def.optional_mod == true, "the mod is marked optional")
    ctx:check(rawget(_G, "LuaRevision") >= 413407, "runs on game 1.2.1 (Lua revision 413407) or later")
    ctx:record("lua_revision", LuaRevision)
    for _, dlc in ipairs({"alan", "norman", "thomas"}) do
        ctx:record("dlc_" .. dlc, IsDlcAvailable(dlc) == true)
    end
    ctx:check(IsDlcAvailable("alan"), "Machine Utopia (alan) is available in this game")
    ctx:check(patched(fp), "passage tool patches are installed at startup")
    ctx:check(fp.Validation.CheckRuntimeApi("scenario") == true, "every engine API the mod uses exists")
end)

HARNESS.scenario("flexible_passages_bent_passage", function(ctx)
    local fp = ready(ctx)
    ctx:check(patched(fp), "passage tool patches are installed")
    local map, igi = CurrentMap, GetInGameInterface()
    local before = {}
    for _, existing in ipairs(passages()) do before[existing] = true end
    local domes = place_dome_pair(ctx)
    local built
    local ok, failure = pcall(function()
        igi:SetMode("passage_grid", {grid_elements_require_construction = false})
        Sleep(100)
        local dlg, gc = igi.mode_dialog, GetGridConstructionController()
        local starts = table.ifilter(dome_hexes(domes[1]), function(h) return gc:CanExtendFrom(h[1], h[2]) end)
        local ends = dome_hexes(domes[2])
        ctx:check(#starts > 0 and #ends > 0, "both domes expose passage hexes")
        local qb, rb = WorldToHex(domes[2]:GetPos())
        table.sort(starts, function(a, b)
            return HexAxialDistance(a[1], a[2], qb, rb) < HexAxialDistance(b[1], b[2], qb, rb)
        end)
        local tries, anchors = 0, 0
        local function try_from(S)
            local function start()
                gc:UpdateCursor(hex_point(S))
                dlg:TryPlace(hex_point(S))
                return not not gc.starting_point
            end
            if not start() then return end
            local mid_q, mid_r = (S[1] + qb) // 2, (S[2] + rb) // 2
            for ring = 2, 6 do
                for _, dir in ipairs(HexNeighbours) do
                    local M = {mid_q + ring * dir:x(), mid_r + ring * dir:y()}
                    tries = tries + 1
                    Sleep(1)
                    gc:UpdateCursor(hex_point(M))
                    local placed = #gc.placed_points
                    dlg:TryPlace(hex_point(M))
                    if #gc.placed_points > placed then
                        anchors = anchors + 1
                        table.sort(ends, function(a, b)
                            return HexAxialDistance(a[1], a[2], M[1], M[2]) < HexAxialDistance(b[1], b[2], M[1], M[2])
                        end)
                        for _, E in ipairs(ends) do
                            gc:UpdateCursor(hex_point(E))
                            -- A real bend: M is off the straight S-E line.
                            local bent = HexAxialDistance(S[1], S[2], M[1], M[2]) + HexAxialDistance(M[1], M[2], E[1], E[2])
                                > HexAxialDistance(S[1], S[2], E[1], E[2])
                            if bent and gc:CanCompletePassage() then
                                dlg:TryPlace(hex_point(E))
                                return {S = S, M = M, E = E}
                            end
                        end
                    end
                    -- Right-click undoes the anchor (vanilla also drops the start with one group).
                    if #gc.placed_points > 0 or gc.starting_point then dlg:OnMouseButtonDown(nil, "R") end
                    if not gc.starting_point and not start() then return end
                end
            end
            if gc.starting_point then dlg:OnMouseButtonDown(nil, "R") end
        end
        for index = 1, Min(#starts, 6) do
            built = try_from(starts[index])
            if built then break end
        end
        ctx:record("bend_search", string.format("starts=%d ends=%d tries=%d anchors=%d", #starts, #ends, tries, anchors))    end)
    if GetInGameInterfaceMode() ~= "selection" then igi:SetMode("selection") end
    local passage
    if ok and built then
        local list = table.ifilter(passages(), function(p) return not before[p] end)
        ctx:expect_eq(#list, 1, "completing at the second dome builds one passage")
        passage = list[1]
        local through = false
        for _, element in ipairs(passage and passage.elements or empty_table) do
            local q, r = WorldToHex(element)
            if q == built.M[1] and r == built.M[2] then through = true end
        end
        ctx:record("bend", string.format("S=%d,%d M=%d,%d E=%d,%d elements=%d", built.S[1], built.S[2],
            built.M[1], built.M[2], built.E[1], built.E[2], passage and #passage.elements or 0))
        ctx:check(through, "the passage runs through the off-line anchor")
        ctx:wait_for(function() return passage and #(passage.domes_connected or empty_table) == 2 end, 5000)
        ctx:expect_eq(passage and #(passage.domes_connected or empty_table), 2, "the bent passage connects both domes")
        if passage then
            ViewObjectRTS(hex_point(built.M):SetTerrainZ(CurrentMap), 0, nil, 1)
            Sleep(1500)
        end
        ctx:capture("bent_passage")
    end
    if passage and IsValid(passage) then DoneObject(passage) end
    for _, dome in ipairs(domes) do if IsValid(dome) then DoneObject(dome) end end
    if not ok then ctx:fail(tostring(failure)) end
    if not built then ctx:fail("no anchor off the straight line produced a buildable passage") end
end)

HARNESS.scenario("flexible_passages_optional_save_metadata", function(ctx)
    ready(ctx)
    local saved = table.find_value(GetLoadedModsSavegameData(), "id", MOD_ID)
    ctx:check(saved and saved.optional == true, "save metadata marks Flexible Passages optional")
    if not saved then return end
    local absent = table.copy(saved)
    absent.id, absent.provider, absent.provider_id = MOD_ID .. "AbsentFixture", nil, nil
    ctx:expect_eq(GetMissingMods({absent}), nil, "a save made with the mod loads without it, without a missing-mod prompt")
    absent.optional = false
    local missing = GetMissingMods({absent})
    ctx:check(missing and missing[1].id == absent.id, "control: a required missing mod still triggers the native prompt")
end)

HARNESS.scenario("flexible_passages_options_menu", function(ctx)
    local fp = ready(ctx)
    local option_id = fp.Config.OPTION_ENABLED_ID
    local t, text = fp.Localization.Message, fp.Localization.Text
    OpenIngameMainMenu()
    ctx:wait_for(function() return GetInGameMainMenu() end, 8000)
    local menu = GetInGameMainMenu()
    if not menu then ctx:fail("could not open the pause menu") end
    menu:SetMode("Options")
    local function find_list(window)
        if window.Id == "idList" then return window end
        for _, child in ipairs(window) do
            local found = find_list(child)
            if found then return found end
        end
    end
    local function list() return find_list(menu) or empty_table end
    local function row_by_id(id)
        for _, row in ipairs(list()) do if row.Id == id then return row end end
    end
    local function mods_entry()
        for _, row in ipairs(list()) do
            if row.context and row.context.id == "ModOptions" then return row end
        end
    end
    local function settings_row()
        for _, row in ipairs(list()) do
            if row.prop_meta and row.prop_meta.id == option_id then return row end
        end
    end
    local function choose_action(control, id)
        local host = GetDialog(control)
        local action = host:ActionById(id)
        if not action then ctx:fail("native Options action is missing: " .. id) end
        action:OnAction(host, "keyboard")
    end
    local function switch_language(language)
        if SetLanguage(language) then
            MountLanguage()
            LoadTranslationTables()
        end
    end

    ctx:wait_for(mods_entry, 5000)
    if not mods_entry() then ctx:fail("Options has no shared Mods category") end
    local language_before = GetLanguage()
    local languages = {"English", "Brazilian", "French", "German", "Polish", "Russian", "Schinese", "Spanish", "Turkish"}
    local headings = {English = "MODS", Brazilian = "MODS", French = "MODS", German = "MODS",
        Polish = "MODY", Russian = "МОДЫ", Schinese = "模组", Spanish = "MODS", Turkish = "MODLAR"}
    local ok, failure = pcall(function()
        for _, language in ipairs(languages) do
            switch_language(language)
            local row = mods_entry()
            ctx:check(row, language .. " keeps the Mods category visible")
            if row then ctx:expect_eq(TTranslate(row.Text, row.context), headings[language], language .. " Mods heading") end
        end
    end)
    switch_language(language_before)
    if not ok then ctx:fail(tostring(failure)) end

    mods_entry():OnPress()
    ctx:wait_for(function() return row_by_id("idFlexiblePassagesModsEntry") end, 5000)
    local picker = list()
    local function add_peer(id, title)
        local row = MenuEntrySmall:new({Id = id, Text = Untranslated(title)}, picker)
        row:Open()
        return row
    end
    local low, high = add_peer("idAlphaModFixture", "Alpha test mod"), add_peer("idZuluModFixture", "Zulu test mod")
    local own = row_by_id("idFlexiblePassagesModsEntry")
    if not own then ctx:fail("Flexible Passages is missing from the Mods list") end
    fp.Options.ContentRecreated(picker)
    local low_index, own_index, high_index = table.find(picker, low), table.find(picker, own), table.find(picker, high)
    ctx:check(low_index < own_index and own_index < high_index, "the Mods list is sorted A to Z")
    local cp_row = row_by_id("idCopyAndPasteModsEntry")
    if cp_row then
        ctx:check(table.find(picker, cp_row) < own_index, "Copy & Paste and Flexible Passages share one A to Z list")
    end
    picker:SortChildren()
    ctx:expect_eq(table.find(picker, high), high_index, "sorting again is stable")
    low:delete()
    high:delete()

    own:OnPress()
    ctx:wait_for(settings_row, 5000)
    local info_row = row_by_id("idFlexiblePassagesInfoEntry")
    if not info_row then ctx:fail("Flexible Passages has no Info entry") end
    ctx:expect_eq(list()[1], info_row, "Info is the first entry")
    info_row:OnPress()
    local function guide() return row_by_id("idFlexiblePassagesInfoPanel") end
    ctx:wait_for(guide, 5000)
    if not guide() then ctx:fail("Info did not open the description") end
    ctx:check(IsKindOf(guide(), "InfopanelSection"), "the description uses the native infopanel section")
    local function check_guide()
        local lines = table.ifilter(guide().idContent, function(child)
            return IsKindOfClasses(child, "InfopanelText", "InfopanelSectionTitle")
        end)
        ctx:expect_eq(#lines, 16, GetLanguage() .. " description has the intro and four sections")
        local expected = text(t("info_option_enabled", {option = t("option_enabled")}))
        local found = false
        for _, line in ipairs(lines) do
            if TTranslate(line.Text, line.context):find(expected, 1, true) then found = true end
        end
        ctx:check(found, GetLanguage() .. " description names the option")
    end
    local guide_ok, guide_failure = pcall(function()
        for _, language in ipairs(languages) do
            switch_language(language)
            check_guide()
        end
    end)
    switch_language(language_before)
    if not guide_ok then ctx:fail(tostring(guide_failure)) end
    ctx:capture("flexible_passages_info")
    choose_action(guide(), "cancel")
    ctx:wait_for(settings_row, 5000)
    ctx:expect_eq(guide(), nil, "Back closes the description")

    local control = settings_row()
    local checkbox = control and control.idFlexiblePassagesCheckbox
    ctx:check(IsKindOf(checkbox, "XCheckButton"), "the toggle uses a native checkbox")
    if not checkbox then ctx:fail("toggle checkbox was not built") end
    ctx:check(checkbox:GetCheck(), "the toggle starts ticked")
    control:OnMouseButtonDown(nil, "L")
    ctx:check(not checkbox:GetCheck(), "clicking the row unticks it")
    ctx:check(patched(fp), "an unapplied change leaves the passage tool alone")
    choose_action(control, "applyOptions")
    ctx:wait_for(function() return not fp.State.active end, 5000)
    ctx:check(not fp.State.active and GridConstructionController.Activate ~= fp.State.patched_activate,
        "applying an unticked toggle restores the vanilla passage tool")
    ctx:expect_eq(GetAccountStorageOptionValue(option_id), false, "the choice is stored in account options, not the save")

    ctx:wait_for(function() return row_by_id("idFlexiblePassagesModsEntry") end, 5000)
    row_by_id("idFlexiblePassagesModsEntry"):OnPress()
    ctx:wait_for(settings_row, 5000)
    control = settings_row()
    ctx:check(not control.idFlexiblePassagesCheckbox:GetCheck(), "reopening shows the saved unticked state")
    control:OnMouseButtonDown(nil, "L")
    choose_action(control, "applyOptions")
    ctx:wait_for(function() return patched(fp) end, 5000)
    ctx:check(patched(fp), "applying a ticked toggle reinstalls the passage tool patches")
    ctx:expect_eq(GetAccountStorageOptionValue(option_id), true, "the stored choice is back on")
    CloseIngameMainMenu()
end)
