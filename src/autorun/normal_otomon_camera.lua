--- Normal Monsties Size | Egg Targaryen
local camera = require("NormalOtomonScale.camera")
local defaults = require("NormalOtomonScale.defaults")
local config = require("NormalOtomonScale.config")
local language = require("NormalOtomonScale.i18n")
local name = require("NormalOtomonScale.names")
local settings = config.settings

camera.start(function(id, mode, original)
    if not settings.enabled then return nil end
    return config.values(id, mode, original)
end)

local modeIndex = {}
for index, mode in ipairs(camera.modes) do modeIndex[mode] = index end
local accent, muted = 0xFFF3D175, 0xFFC0B7AA
local green, gold, red = 0xFF9EE883, 0xFF68CDFF, 0xFF8282FF
local selectedId, selectedMode
local search, listId, confirmId, choices = ""
local dirty, saved, saveError

local function separator()
    if imgui.separator then imgui.separator() else imgui.text(" ") end
end

local function changed()
    dirty, saved, saveError = true, false, nil
    camera.refresh()
end

local function setProfile(id, profile)
    if not settings.monsties[id] or not profile then
        choices, confirmId = nil, nil
    end
    settings.monsties[id] = profile
    changed()
end

local function sliders(t, v)
    local edited = false
    for _, axis in ipairs({ "x", "y", "z" }) do
        local range = axis == "z" and 60 or 20
        local moved, value = imgui.slider_float(t.axes[axis], v[axis],
            math.min(-range, v[axis]), math.max(range, v[axis]), "%.3f")
        -- An untouched float widget can still return a lower-precision value.
        if moved then
            v[axis] = value
            edited = true
        end
    end
    return edited
end

local function advanced(t, current, profile)
    imgui.text_colored(t.actionHint, muted)
    -- Leave the initial choice unset until the camera reports a mode or the user edits it.
    selectedMode = selectedMode or modeIndex[current.mode]
    local picked, index = imgui.combo(t.action, selectedMode or 1, t.actions)
    if picked then selectedMode = index end
    local mode = camera.modes[selectedMode or 1]
    local delta = profile.actions[mode] or { x = 0, y = 0, z = 0 }
    imgui.push_id(mode)
    local edited = sliders(t, delta)
    if edited then
        selectedMode = selectedMode or 1
        profile.actions[mode] = delta
    end
    if imgui.button(t.resetAction) and profile.actions[mode] then
        profile.actions[mode] = nil
        edited = true
    end
    imgui.pop_id()
    return edited
end

local function drawCurrent(t, lang, current)
    local id = current.id
    if selectedId ~= id then
        selectedId, selectedMode = id, nil
        choices, confirmId = nil, nil
    end
    local index = modeIndex[current.mode]
    imgui.text_colored(t.mount .. "  " .. name(id, lang), accent)
    imgui.same_line()
    imgui.text_colored(settings.monsties[id] and t.custom or t.default, muted)
    imgui.text(t.current .. "  " .. (t.actions[index] or t.unknown))

    separator()
    imgui.text_colored(t.offset, accent)
    local profile = settings.monsties[id] or config.newProfile()
    local picked, base = imgui.combo(t.base, profile.base == "auto" and 1 or 2, t.bases)
    if picked then profile.base = base == 1 and "auto" or "original" end
    if profile.base == "auto" and not defaults.ratios[id] then imgui.text_colored(t.noRatio, gold) end
    local edited = sliders(t, profile.offset) or picked

    if imgui.tree_node(t.advanced .. "###actions") then
        edited = advanced(t, current, profile) or edited
        imgui.tree_pop()
    end
    if imgui.button(t.reset) and settings.monsties[id] then
        setProfile(id, nil)
    elseif edited then
        setProfile(id, config.customProfile(profile))
    end
end

local function buildChoices(lang)
    local ids, names = {}, {}
    local query = search:lower()
    for id in pairs(settings.monsties) do
        local label = name(id, lang)
        if label:lower():find(query, 1, true) or id:lower():find(query, 1, true) then
            ids[#ids + 1] = id
            names[id] = label
        end
    end
    table.sort(ids, function(a, b)
        if names[a] == names[b] then return a < b end
        return names[a] < names[b]
    end)
    local labels, index = {}, 1
    for i, id in ipairs(ids) do
        labels[i] = names[id]
        if id == listId then index = i end
    end
    return { lang = lang, ids = ids, labels = labels, index = index }
end

local function showVector(label, v)
    imgui.text(string.format("%s  X %.3f  Y %.3f  Z %.3f", label, v.x, v.y, v.z))
end

local function drawList(t, lang, count)
    if count == 0 then
        imgui.text_colored(t.empty, muted)
        return
    end
    local edited, query = imgui.input_text(t.search, search)
    if edited then search, choices = query, nil end
    if not choices or choices.lang ~= lang then
        choices, confirmId = buildChoices(lang), nil
    end
    if #choices.ids == 0 then
        imgui.text_colored(t.noMatch, gold)
        return
    end

    local picked, index = imgui.combo(t.select, choices.index, choices.labels)
    if picked then choices.index, confirmId = index, nil end
    listId = choices.ids[choices.index]
    local profile = settings.monsties[listId]
    imgui.push_id(listId)
    imgui.text_colored(t.base .. "  " .. t.bases[profile.base == "auto" and 1 or 2], accent)
    showVector(t.offset, profile.offset)
    if next(profile.actions) and imgui.tree_node(t.details) then
        for i, mode in ipairs(camera.modes) do
            local delta = profile.actions[mode]
            if delta then showVector(t.actions[i], delta) end
        end
        imgui.tree_pop()
    end
    if confirmId == listId then
        imgui.text_colored(t.remove .. "  " .. choices.labels[choices.index], red)
        if imgui.button(t.confirm) then setProfile(listId, nil) end
        imgui.same_line()
        if imgui.button(t.cancel) then confirmId = nil end
    elseif imgui.button(t.remove) then
        confirmId = listId
    end
    imgui.pop_id()
end

re.on_draw_ui(function()
    local t, lang = language()
    if not imgui.tree_node(t.title .. "###NormalOtomonScale") then
        choices, confirmId = nil, nil
        return
    end
    local toggled, enabled = imgui.checkbox(t.enabled, settings.enabled)
    if toggled then
        settings.enabled = enabled
        changed()
    end
    if camera.error then imgui.text_colored(t.cameraError, red) end
    if config.loadError then imgui.text_colored(t.loadError, red) end
    local current = camera.current
    if current then
        imgui.push_id(current.id)
        drawCurrent(t, lang, current)
        imgui.pop_id()
    else
        selectedId = nil
        imgui.text_colored(t.ride, muted)
    end

    separator()
    local count = 0
    for _ in pairs(settings.monsties) do count = count + 1 end
    if imgui.tree_node(t.list .. " (" .. count .. ")###monsties") then
        drawList(t, lang, count)
        imgui.tree_pop()
    else
        choices, confirmId = nil, nil
    end

    separator()
    if not config.loadError then
        if imgui.button(t.save) then
            local ok, message = config.save()
            if ok then
                dirty, saved, saveError = false, true, nil
            else
                saveError = message
                log.error("[NormalOtomonScale] " .. config.path .. " " .. message)
            end
        end
        if saveError then
            imgui.text_colored(t.saveError, red)
        elseif dirty or saved then
            imgui.same_line()
            imgui.text_colored(dirty and t.dirty or t.saved, dirty and gold or green)
        end
    end
    imgui.text_colored(defaults.version .. " | Egg Targaryen", muted)
    imgui.tree_pop()
end)
