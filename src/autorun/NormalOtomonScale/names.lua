local fixedIds, getData, getText
local cachedLanguage, names

local function nameGuid(id)
    -- Data() needs both resources, which may still be loading at the title screen.
    local manager = sdk.get_managed_singleton("app.VariousDataManager")
    local settings = manager and manager:call("get_Setting()")
    local otomon = settings and settings:call("get_OtomonData()")
    local index = otomon and otomon:get_field("OtomonDataIndex")
    if not index or not otomon:get_field("_Base") then return nil end

    fixedIds = fixedIds or sdk.find_type_definition("app.OtomonDef.ID_Fixed")
    local field = fixedIds:get_field(id)
    local fixed = field and tonumber(field:get_data(nil))
    if not fixed then return nil end

    getData = getData or sdk.find_type_definition("app.OtomonDef"):get_method("Data(app.OtomonDef.ID_Fixed)")
    local row = getData(nil, fixed)
    local rowId = row and row:call("get_otomonId()")
    local value = rowId and tonumber(rowId:call("get_Value()"))
    -- Missing models can resolve to row zero. Compare the same 32 bits regardless of sign.
    if not value or (value & 0xffffffff) ~= (fixed & 0xffffffff) then return nil end
    return row:call("get_otomonName()")
end

local function readText(guid, lang)
    getText = getText or sdk.find_type_definition("via.gui.message"):get_method("get(System.Guid, via.Language)")
    local text = getText(nil, guid, lang)
    if text then
        text = tostring(text)
        if text:find("%S") and not text:find("#Rejected#", 1, true) then return text end
    end
end

return function(id, lang)
    if cachedLanguage ~= lang then
        cachedLanguage, names = lang, {}
    end
    if names[id] then return names[id] end

    local ok, guid = pcall(nameGuid, id)
    if not ok or not guid then return id end
    local found, text = pcall(readText, guid, lang)
    if found and text then
        names[id] = text
        return text
    end
    -- Retry the requested language next time if only English is ready.
    if lang ~= 1 then
        found, text = pcall(readText, guid, 1)
        if found and text then return text end
    end
    return id
end
